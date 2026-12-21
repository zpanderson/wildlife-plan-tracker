import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_routes.dart';
import '../../../core/app/app_theme.dart';
import '../../../core/app/census_providers.dart';
import '../../../core/data/census_mappers.dart';
import '../../../core/data/census_service.dart';
import '../../../core/data/entry_service.dart' show EntryService;
import '../../../core/data/providers.dart';
import '../../../core/data/repositories/local_settings_repository.dart';
import '../../../core/data/write/stamp.dart' show newId;
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_texts.dart';
import '../../../core/domain/census/count_lines.dart';
import '../../../core/domain/census/species.dart';
import '../../../core/domain/census/species_list.dart';
import '../../../core/domain/census/tally.dart';
import '../../../core/platform/screen_awake.dart';
import '../../../core/widgets/asked.dart';
import '../../../core/widgets/entry_texts.dart';
import '../../../core/widgets/entry_tile.dart' show offerUndoOfDelete;
import '../../../core/widgets/species_picker.dart';
import '../entry_providers.dart';
import '../entry_screen.dart' show EntryGone;

/// Puts the tally of [entryId] in the place of the form on top of
/// [router]'s stack (S07-9 AC1): the form goes, with the "Log work" steps
/// under it ("Pick a practice", "Unplanned work"), and the tally opens on
/// the screen under them, so Back from the tally returns to where "Log
/// work" was tapped (or to the count's Entry screen, under its "Edit
/// entry"). A form with nothing under it (opened by a notification) is
/// replaced.
void replaceWithTally(GoRouter router, String entryId) {
  final tally = AppRoutes.tally(entryId);
  if (!router.canPop()) {
    unawaited(router.pushReplacement<void>(tally));
    return;
  }
  final matches = router.routerDelegate.currentConfiguration.matches;
  var steps = 0;
  for (var i = matches.length - 2; i >= 0; i--) {
    final match = matches[i];
    if (match is! ImperativeRouteMatch) break;
    final path = match.matches.uri.path;
    if (path != AppRoutes.logPick && path != AppRoutes.logUnplanned) break;
    steps++;
  }
  for (var i = 0; i <= steps; i++) {
    router.pop();
  }
  unawaited(router.push<void>(tally));
}

/// The theme the tally is built with (S07-9 AC2; D62): the app's dark
/// theme, on a black ground, whatever the phone's theme, with its text in
/// full white (S08-3, C4). Everything the tally draws reads this theme,
/// its top line and undo bar included, and so do its own dialogs (S08-3,
/// C1; Q287: it stays dark at midday).
final ThemeData tallyTheme = darkTheme.copyWith(
  scaffoldBackgroundColor: Colors.black,
  colorScheme: darkTheme.colorScheme.copyWith(
    surface: Colors.black,
    onSurface: Colors.white,
  ),
  appBarTheme: const AppBarTheme(backgroundColor: Colors.black),
);

/// The tally's type (S08-3, C4): a tile's label at 22 sp, its number at
/// 48 sp, both full white; they shrink only to fit (D47).
abstract final class TallyType {
  static const label = 22.0;
  static const number = 48.0;
}

/// [child], a dialog over the tally, in the tally's theme (S08-3, C1): a
/// dialog takes the theme of the context it was opened from, which is
/// the phone's.
Widget _inTallyTheme(Widget child) => Theme(data: tallyTheme, child: child);

/// A token that is still current while its screen is mounted: after a
/// tap's write, what changes only the tally's own numbers needs no more
/// (D48); what announces checks the route ([SheetAsking.ask]).
final class _Mounted {
  _Mounted(this._state);

  final State<StatefulWidget> _state;

  bool get still => _state.mounted;
}

/// A tap made in this tally, for the undo bar: its class or species as
/// named on its button or chip, and the number after it (a button's
/// class count, a chip's species total; [undoBarCount]).
final class _Tapped {
  _Tapped(this.tap, this.label, this.after);

  final TallyTap tap;
  final String label;
  final int after;
}

/// The tally (S07-9; D58, D62; design 6.1, "The tally"):
/// `/log/<id>/tally`. Dark whatever the theme, with the screen kept on
/// while it shows. The top line names the route, the time since the start
/// and the four buttons' total; the undo bar names the last tap; the four
/// buttons (the main species' buck, doe, fawn and unidentified, Q255) fill
/// the lower two thirds, each adding one at a tap, with a short vibration;
/// above them, a chip for each other species counted; under them, "+
/// Species" and "Finish" (S08-3). A long press sets a count. "Finish"
/// stores the end time and opens the count's Entry screen with its form on
/// top.
///
/// Every tap is a row once its write commits (D58): the number changes
/// first, and a write that fails steps it back. Leaving the tally any
/// other way loses nothing.
class TallyScreen extends ConsumerStatefulWidget {
  const TallyScreen({super.key, required this.entryId});

  final String entryId;

  @override
  ConsumerState<TallyScreen> createState() => _TallyScreenState();
}

class _TallyScreenState extends ConsumerState<TallyScreen>
    with SheetAsking<TallyScreen> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _ledger = TallyLedger();

  /// Taps made in this tally, the last on top (AC4). A "Set the count"
  /// takes the taps of the pair it set out (S07-26).
  final _taps = <_Tapped>[];

  /// Species added with "+" in this tally, in order: each keeps its chip.
  final _added = <String>[];

  /// The survey's lines as last read.
  List<CountLine> _lines = const [];

  late final ScreenAwake _awake;

  /// Whether the screen was last asked to stay on.
  bool? _keptOn;

  /// The tally's own dialogs and the species picker over it: the screen
  /// stays on while they show.
  var _covering = 0;

  /// The time since the start moves on.
  Timer? _ticker;

  var _finishing = false;

  @override
  void initState() {
    super.initState();
    _awake = ref.read(screenAwakeProvider);
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keepAwake();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (_keptOn ?? false) unawaited(_awake.keepOn(false));
    super.dispose();
  }

  /// The screen stays on while the tally shows: its route is the current
  /// one, or only its own dialogs or picker cover it (AC2). Anything else
  /// over it, or leaving it, lets the screen sleep.
  void _keepAwake() {
    final on = (ModalRoute.of(context)?.isCurrent ?? true) || _covering > 0;
    if (on == _keptOn) return;
    _keptOn = on;
    unawaited(_awake.keepOn(on));
  }

  void _cover(bool covering) {
    _covering += covering ? 1 : -1;
    if (mounted) _keepAwake();
  }

  void _say(String text) => _messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  int _nowMinute() {
    final now = ref.read(clockProvider)().toLocal();
    return now.hour * 60 + now.minute;
  }

  // -------------------------------------------------------------------------
  // Taps (AC3, AC4, AC6)

  /// A tap of [key]: shown at once, with a short vibration; its line is
  /// written next (AC3). The undo bar names [label] with the button's
  /// number after the tap, or with [chip] the chip's (S07-26).
  void _tap(String surveyId, CountKey key, String label, {bool chip = false}) {
    if (_finishing) return;
    unawaited(HapticFeedback.lightImpact());
    final tap = _ledger.tap(key.speciesKey, key.classKey, newId());
    final after = undoBarCount(
      _ledger.shown(_lines),
      key.speciesKey,
      key.classKey,
      chip: chip,
    );
    setState(() => _taps.add(_Tapped(tap, label, after)));
    unawaited(_writeTap(surveyId, key, tap));
  }

  Future<void> _writeTap(String surveyId, CountKey key, TallyTap tap) async {
    final alive = _Mounted(this);
    final asked = ask();
    final census = ref.read(censusServiceProvider);
    try {
      await census.addTap(surveyId, key, lineId: tap.lineId);
      if (!alive.still) {
        // Undone before its write ended, and the tally has gone since.
        if (tap.undone) unawaited(_quietUndo(census, tap.lineId));
        return;
      }
      setState(() => _ledger.committed(tap));
      if (tap.undone) await _undoLine(census, tap.lineId, asked);
    } on Exception {
      if (!alive.still) return;
      setState(() {
        _ledger.failed(tap);
        _taps.removeWhere((t) => identical(t.tap, tap));
      });
      if (asked.still) _say(TallyTexts.tapFailed);
    }
  }

  /// "Undo" (AC4): removes the last tap's line; the bar then names the one
  /// before.
  void _undoLast() {
    if (_taps.isEmpty) return;
    final last = _taps.removeLast();
    final lineId = _ledger.undo(last.tap);
    setState(() {});
    // Still being written: its write removes it once committed.
    if (lineId == null) return;
    unawaited(_undoLine(ref.read(censusServiceProvider), lineId, ask()));
  }

  Future<void> _undoLine(
    CensusService census,
    String lineId,
    Asked asked,
  ) async {
    final alive = _Mounted(this);
    try {
      await census.undoTap(lineId);
      if (!alive.still) return;
      setState(() => _ledger.undoDone(lineId));
    } on Exception {
      if (!alive.still) return;
      setState(() => _ledger.undoFailed(lineId));
      if (asked.still) _say(TallyTexts.countFailed);
    }
  }

  static Future<void> _quietUndo(CensusService census, String lineId) async {
    try {
      await census.undoTap(lineId);
    } on Exception {
      // The tally has gone: the line stays, as a tap would.
    }
  }

  // -------------------------------------------------------------------------
  // "Set the count" (AC5, AC6)

  /// A long press on a button ([classKey] given) or a chip (null: the
  /// species' total, written to its `unidentified` lines, Q255).
  Future<void> _setCount({
    required String surveyId,
    required String speciesKey,
    String? classKey,
    required String label,
    required int current,
    int others = 0,
  }) async {
    if (_finishing) return;
    final asked = ask();
    final census = ref.read(censusServiceProvider);
    int? value;
    _cover(true);
    try {
      value = await showDialog<int>(
        context: context,
        builder: (_) => _inTallyTheme(
          _SetCountDialog(label: label, current: current, min: others),
        ),
      );
    } finally {
      _cover(false);
    }
    if (!asked.still) return;
    if (value == null) return;
    final key = (speciesKey: speciesKey, classKey: classKey ?? tallyChipClass);
    // The pair's taps so far leave the undo history once the set is
    // written, so "Undo" never reaches behind it (S07-26); a failed set
    // leaves the history as it was. A set to the number shown writes
    // nothing and takes them out all the same.
    final setOver = [
      for (final tapped in _taps)
        if (tapped.tap.speciesKey == key.speciesKey &&
            tapped.tap.classKey == key.classKey)
          tapped,
    ];
    if (value != current) {
      final alive = _Mounted(this);
      try {
        await census.setCount(surveyId, key, value - others);
      } on Exception {
        if (!asked.still) return;
        _say(TallyTexts.countFailed);
        return;
      }
      // The history is the tally's own, so it changes while the tally is
      // mounted, even under another screen (D48).
      if (!alive.still) return;
    }
    if (setOver.isEmpty) return;
    setState(() => _taps.removeWhere(setOver.contains));
  }

  /// "+" (AC6): the species picker (S07-5); the species picked is counted
  /// once and keeps its chip.
  Future<void> _addSpecies({
    required String propertyId,
    required String surveyId,
    required String mainKey,
  }) async {
    if (_finishing) return;
    final asked = ask();
    SpeciesInfo? picked;
    _cover(true);
    try {
      picked = await SpeciesPicker.open(context, propertyId: propertyId);
    } finally {
      _cover(false);
    }
    if (!asked.still) return;
    if (picked == null) return;
    final key = (speciesKey: picked.key, classKey: tallyChipClass);
    if (picked.key == mainKey) {
      _tap(surveyId, key, picked.classLabel(tallyChipClass).label);
      return;
    }
    if (!_added.contains(picked.key)) _added.add(picked.key);
    _tap(surveyId, key, picked.name, chip: true);
  }

  // -------------------------------------------------------------------------
  // "Finish" (AC9)

  /// Asks once, stores the end time (now), clears `census.activeRun` and
  /// replaces the tally with the count's Entry screen, its form open on top
  /// for the weather and notes. A delete there still offers "Undo".
  Future<void> _finish(String surveyId) async {
    if (_finishing) return;
    final asked = ask();
    final router = GoRouter.of(context);
    // The app's messenger, under the tally's own: the Entry screen that
    // replaces the tally isn't `openEntry`'s, so "Undo" shows here.
    final messenger = ScaffoldMessenger.of(context);
    final census = ref.read(censusServiceProvider);
    final entries = ref.read(entryServiceProvider);
    final settings = ref.read(localSettingsRepositoryProvider);
    final end = _nowMinute();
    bool? finish;
    _cover(true);
    try {
      finish = await showDialog<bool>(
        context: context,
        builder: (context) => _inTallyTheme(
          AlertDialog(
            title: const Text(TallyTexts.finishTitle),
            content: Text(TallyTexts.finishMessage(end)),
            actions: [
              TextButton(
                key: const ValueKey('tally-finish-keep'),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(TallyTexts.keepCounting),
              ),
              TextButton(
                key: const ValueKey('tally-finish-confirm'),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(TallyTexts.finish),
              ),
            ],
          ),
        ),
      );
    } finally {
      _cover(false);
    }
    if (!asked.still) return;
    if (finish != true) return;
    setState(() => _finishing = true);
    try {
      await census.finish(surveyId, end);
    } on Exception {
      if (!asked.still) {
        if (mounted) setState(() => _finishing = false);
        return;
      }
      setState(() => _finishing = false);
      _say(TallyTexts.countFailed);
      return;
    }
    if (!asked.still) return;
    await _clearActiveRun(settings, widget.entryId);
    if (!asked.still) return;
    _openFinished(router, messenger, entries, widget.entryId);
  }

  /// Clears `census.activeRun` while it names [entryId]. A setting that
  /// can't be written is cleared when next read: the count has its end
  /// time (S07-3 AC14).
  static Future<void> _clearActiveRun(
    LocalSettingsRepository settings,
    String entryId,
  ) async {
    try {
      await settings.removeValue(SettingKeys.censusActiveRun, entryId);
    } on Exception {
      // As above.
    }
  }

  /// The count's Entry screen in the tally's place, with its form on top.
  static void _openFinished(
    GoRouter router,
    ScaffoldMessengerState messenger,
    EntryService entries,
    String entryId,
  ) {
    unawaited(
      router
          .pushReplacement<Object?>(AppRoutes.entry(entryId))
          .then((result) => offerUndoOfDelete(messenger, entries, result)),
    );
    unawaited(router.push<bool>(AppRoutes.editEntry(entryId)));
  }

  // -------------------------------------------------------------------------
  // The screen

  /// Back when nothing is under the tally (a form a notification opened was
  /// replaced): Home.
  Widget? _leading(BuildContext context) {
    if (GoRouter.of(context).canPop()) return null;
    return BackButton(onPressed: () => context.go(AppRoutes.home));
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: tallyTheme,
      child: ScaffoldMessenger(
        key: _messengerKey,
        child: Scaffold(
          // "Finish" is in the bottom row, under the thumb (S08-3, C3).
          appBar: AppBar(
            leading: _leading(context),
            title: Text(censusKindLabel(CensusKind.count)),
          ),
          // A Builder, so the body reads the tally's theme, not the
          // phone's (S08-3, C1).
          body: SafeArea(top: false, child: Builder(builder: _body)),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final entry = ref.watch(entryProvider(widget.entryId));
    final census = ref.watch(entryCensusProvider(widget.entryId));
    if (entry.hasError || census.hasError) {
      return const _Centered(EntryTexts.loadFailed);
    }
    if (!entry.hasValue || !census.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final row = entry.requireValue;
    final survey = census.requireValue.survey;
    if (row == null || survey == null) return const EntryGone();
    final lines = ref.watch(surveyLinesProvider(survey.id));
    final species = ref.watch(propertySpeciesListProvider(row.propertyId));
    if (lines.hasError) return const _Centered(EntryTexts.loadFailed);
    if (species.hasError) {
      return const _Centered(speciesListLoadFailedMessage);
    }
    if (!lines.hasValue || !species.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    _lines = [for (final line in lines.requireValue) line.toCountLine()];
    _ledger.observe(_lines);
    final list = species.requireValue;
    final mainKey = mainSpeciesKey(list.catalog, list.rows.values);
    if (mainKey == null) {
      return const _Centered(speciesListLoadFailedMessage);
    }
    final main = list.info(mainKey);
    final shown = _ledger.shown(_lines);
    final buttons = [
      for (final classKey in tallyButtonClasses)
        (
          classKey: classKey,
          label: main.classLabel(classKey).label,
          count: shown.count(mainKey, classKey),
        ),
    ];
    var counted = 0;
    for (final button in buttons) {
      counted += button.count;
    }
    final chips = [
      for (final key in shown.speciesKeys)
        if (key != mainKey) key,
      for (final key in _added)
        if (!shown.speciesKeys.contains(key)) key,
    ];
    final startMinute = survey.startMinute;
    final top = tallyTopLine(
      routeName: ref.watch(countRouteNameProvider(widget.entryId)).value,
      elapsedMinutes: startMinute == null
          ? null
          : _elapsedMinutes(row.startDate, startMinute),
      counted: main.counted(counted),
    );
    final theme = Theme.of(context);
    final last = _taps.lastOrNull;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The buttons and the bottom row ("+ Species", "Finish") fill the
        // lower two thirds and keep their size at any text size; the top
        // line scrolls (D47). The chips of other species sit above the
        // buttons, in the top third (S08-3, C3).
        final lower = constraints.maxHeight * 2 / 3;
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('tally-top'),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  top,
                  key: const ValueKey('tally-top-line'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            if (last != null)
              _UndoBar(
                text: undoBarText(last.label, last.after),
                onUndo: _finishing ? null : _undoLast,
              ),
            if (chips.isNotEmpty)
              SizedBox(
                height: _chipsHeight,
                child: ListView(
                  key: const ValueKey('tally-chips'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  children: [
                    for (final key in chips) _chip(survey.id, list, key, shown),
                  ],
                ),
              ),
            SizedBox(
              height: lower,
              child: Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: _Buttons(
                        children: [
                          for (final button in buttons)
                            _CountButton(
                              key: ValueKey('tally-button-${button.classKey}'),
                              label: button.label,
                              count: button.count,
                              onTap: () => _tap(survey.id, (
                                speciesKey: mainKey,
                                classKey: button.classKey,
                              ), button.label),
                              onLongPress: () => _setCount(
                                surveyId: survey.id,
                                speciesKey: mainKey,
                                classKey: button.classKey,
                                label: button.label,
                                current: button.count,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  _BottomRow(
                    onSpecies: () => _addSpecies(
                      propertyId: row.propertyId,
                      surveyId: survey.id,
                      mainKey: mainKey,
                    ),
                    onFinish: _finishing ? null : () => _finish(survey.id),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// The chips' row height: a 48 dp chip and its gaps.
  static const _chipsHeight = 64.0;

  Widget _chip(
    String surveyId,
    PropertySpeciesList list,
    String speciesKey,
    SurveyTotals shown,
  ) {
    final info = list.info(speciesKey);
    final total = shown.speciesTotal(speciesKey);
    final others = total - shown.count(speciesKey, tallyChipClass);
    return _TallyChip(
      key: ValueKey('tally-chip-$speciesKey'),
      onTap: () => _tap(
        surveyId,
        (speciesKey: speciesKey, classKey: tallyChipClass),
        info.name,
        chip: true,
      ),
      onLongPress: () => _setCount(
        surveyId: surveyId,
        speciesKey: speciesKey,
        label: info.name,
        current: total,
        others: others,
      ),
      child: Text('${info.name} $total'),
    );
  }

  /// The time since a start at [startMinute] on [date] (a calendar date),
  /// read in the phone's zone; never below 0.
  int _elapsedMinutes(DateTime date, int startMinute) {
    final start = DateTime(
      date.year,
      date.month,
      date.day,
      startMinute ~/ 60,
      startMinute % 60,
    );
    final now = ref.read(clockProvider)().toLocal();
    final minutes = now.difference(start).inMinutes;
    return minutes < 0 ? 0 : minutes;
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}

/// The undo bar (AC4): "Doe · 12" and "Undo".
class _UndoBar extends StatelessWidget {
  const _UndoBar({required this.text, required this.onUndo});

  final String text;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      key: const ValueKey('tally-undo-bar'),
      color: scheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                key: const ValueKey('tally-undo-text'),
                style: TextStyle(color: scheme.onSurface),
              ),
            ),
            TextButton(
              key: const ValueKey('tally-undo'),
              onPressed: onUndo,
              child: const Text(TallyTexts.undo),
            ),
          ],
        ),
      ),
    );
  }
}

/// The four buttons in two rows of two, filling their space.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    Widget row(List<Widget> pair) => Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, button) in pair.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: button),
          ],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(children.sublist(0, 2)),
        const SizedBox(height: 8),
        row(children.sublist(2, 4)),
      ],
    );
  }
}

/// A count button (AC3, AC5): its label and count; the whole button adds
/// one, a long press sets the count. The label shrinks to fit rather than
/// the button (D47).
class _CountButton extends StatelessWidget {
  const _CountButton({
    super.key,
    required this.label,
    required this.count,
    required this.onTap,
    required this.onLongPress,
  });

  final String label;
  final int count;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      label: '$label $count',
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // S08-3 (C4): the label is what the eye aims by.
                    Text(
                      label,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: TallyType.label,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      '$count',
                      key: const ValueKey('tally-button-count'),
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontSize: TallyType.number,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bottom row (S08-3, C3): "+ Species" and a wide "Finish", both
/// outlined and [AppSpace.primaryAction] tall, under the thumb. Their
/// words shrink to fit rather than the buttons (D47).
class _BottomRow extends StatelessWidget {
  const _BottomRow({required this.onSpecies, required this.onFinish});

  final VoidCallback onSpecies;
  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(AppSpace.minTarget, AppSpace.primaryAction),
      foregroundColor: scheme.onSurface,
      side: BorderSide(color: scheme.outline),
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );
    Widget fit(Widget child) => FittedBox(fit: BoxFit.scaleDown, child: child);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: SizedBox(
        height: AppSpace.primaryAction,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 2,
              child: KeyedSubtree(
                key: const ValueKey('tally-chip-add'),
                child: Tooltip(
                  message: TallyTexts.countAnotherSpecies,
                  child: OutlinedButton(
                    style: style,
                    onPressed: onSpecies,
                    child: fit(
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add),
                          SizedBox(width: AppSpace.s),
                          Text(TallyTexts.species),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s),
            Expanded(
              flex: 3,
              child: OutlinedButton(
                key: const ValueKey('tally-finish'),
                style: style,
                onPressed: onFinish,
                child: fit(const Text(TallyTexts.finish)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A chip of the row above the buttons (AC6): another species' name and
/// total, or "+". At least 48 dp high; its label shrinks to fit.
class _TallyChip extends StatelessWidget {
  const _TallyChip({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chip = Material(
      color: scheme.surfaceContainerHigh,
      shape: StadiumBorder(side: BorderSide(color: scheme.outline)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: scheme.onSurface),
                  child: IconTheme.merge(
                    data: IconThemeData(color: scheme.onSurface),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(padding: const EdgeInsets.only(right: 8), child: chip);
  }
}

/// "Set the count" (AC5, AC6): the field labeled with the class or the
/// species, opening with [current], checked as typed (a whole number from
/// [min] to 9,999); "Set" returns the number.
class _SetCountDialog extends StatefulWidget {
  const _SetCountDialog({
    required this.label,
    required this.current,
    required this.min,
  });

  final String label;
  final int current;
  final int min;

  @override
  State<_SetCountDialog> createState() => _SetCountDialogState();
}

class _SetCountDialogState extends State<_SetCountDialog> {
  late final _field = TextEditingController(text: '${widget.current}');

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  String? get _error => setCountError(_field.text, min: widget.min);

  void _set() {
    if (_error != null) return;
    Navigator.of(context).pop(readSetCount(_field.text));
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return AlertDialog(
      title: const Text(TallyTexts.setTitle),
      content: TextField(
        key: const ValueKey('tally-set-field'),
        controller: _field,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: widget.label, errorText: error),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _set(),
      ),
      actions: [
        TextButton(
          key: const ValueKey('tally-set-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(TallyTexts.cancel),
        ),
        TextButton(
          key: const ValueKey('tally-set-confirm'),
          onPressed: error == null ? _set : null,
          child: const Text(TallyTexts.set),
        ),
      ],
    );
  }
}
