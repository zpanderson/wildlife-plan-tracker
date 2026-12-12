import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app/form_guards.dart';
import '../domain/form_changes.dart';
import '../domain/write_refusal.dart';
import 'discard_guard.dart' show askDiscardChanges;
import 'saving_notice.dart';

/// Where a guarded form is in its life (D42, S05-19).
enum FormPhase {
  /// Open, nothing asked and no Save running.
  editing,

  /// A question shows: "Discard changes?" (or the form's own), or Save's
  /// own question between its check and its write. Not busy: Back and a
  /// tapped reminder ask as while editing.
  asking,

  /// Save checks the fields (bringing the first error into view): busy.
  checking,

  /// Save writes, or waits for what it started (the entry form's photos
  /// and position), or goes where it closes to: busy.
  writing,

  /// "Discard" was chosen: the form drops what it holds and closes, or is
  /// replaced. Nothing is asked again.
  discarding,

  /// The form has saved or been discarded and is leaving, or has gone.
  closed,
}

/// One of a form's inputs that isn't a text controller (D42): [value] is
/// what the snapshot holds (it may hold controllers too), and
/// [listenables] say when it may have changed without a rebuild (a photo
/// list, an owner card's fields while the card is blank, so it isn't
/// listed).
final class FormInput {
  const FormInput(this.value, {this.listenables = const []});

  final Object? value;
  final Iterable<Listenable> listenables;
}

/// The one owner of a guarded form's life (D42, S05-19): its inputs, its
/// question, its discard and its Save, in one state ([phase]) that the
/// form's `DiscardGuard` and the registry ([FormGuards]) read.
///
/// The form makes one session and gives it to its `DiscardGuard`. It gives
/// its inputs once ([FormSession.new]'s `inputs`), as a list of raw values
/// (texts as typed, selections; see `inputsChanged`): a
/// [TextEditingController] or another [ValueListenable] in it stands for
/// its value and is listened to, and a [FormInput] adds what to listen to
/// for any other value. So an input given is both in the snapshot and
/// listened to; one left out is the only way to forget one. The snapshot is
/// taken when the guard is first built ([start]): build it once the form's
/// values are filled in (an edit's, once loaded). Values set with
/// `setState` are read again when the form rebuilds.
///
/// [save] runs the form's Save in phases: checking (busy), an optional
/// question (not busy), writing (busy) and what follows a write (busy
/// until the form leaves). While busy, Back and a tapped reminder show
/// "Saving…" ([savingText]) instead of asking, and a pushed reminder is
/// dropped (S04-25, S04-34 AC10, S04-47). A refused write
/// ([isWriteRefusal]) shows the form's message and the form stays.
///
/// A form's discard is cleanup (D42): it never stops a navigation or Back,
/// an error in it is reported, and what it leaves is swept (D3). So a form
/// is never kept after its discard ran.
class FormSession extends ChangeNotifier {
  FormSession({
    required this._inputs,
    this._ask,
    this._discard,
    this.savingText = DiscardTexts.saving,
  });

  /// The form's raw inputs now.
  final Object? Function() _inputs;

  /// The form's own question, true for "Discard" (the entry form's
  /// "Discard 3 new photos?"); else "Discard changes?".
  final Future<bool> Function()? _ask;

  /// Drops what the form holds that isn't saved, after "Discard" and before
  /// the form closes or is replaced.
  final Future<void> Function()? _discard;

  /// What Back and a tapped reminder show while Save runs.
  final String savingText;

  late final _notice = SavingNotice(text: savingText);

  var _started = false;
  Object? _snapshot;

  /// The listenables found in the inputs at the last read.
  var _listening = <Listenable>{};

  /// Whether the inputs differed from the snapshot at the last read.
  var _changed = false;

  /// The guard's context while it is mounted, and the registry it joined.
  BuildContext? _context;
  FormGuards? _guards;

  /// Save's phase while a save runs: checking, asking or writing.
  FormPhase? _savePhase;

  /// Which save runs, so a save that ended (the form left meanwhile) goes
  /// no further.
  var _run = 0;

  /// "Discard" was chosen (from Back or a tapped reminder).
  var _discarding = false;

  /// The form's discard, once it has begun: it runs once.
  Future<void>? _discardRun;

  var _closed = false;

  /// The question showing, shared by Back and a tapped reminder that come
  /// while it shows, so the user sees one dialog (D04-12).
  Future<bool>? _question;

  /// Set while a tapped reminder's navigation has asked this form and not
  /// yet gone on or been dropped; completes with whether it replaced the
  /// form: true when the form goes, false when it was kept (D04-12).
  Completer<bool>? _replacing;

  /// A Back that shared the reminder's question waits for [_replacing].
  var _backWaits = false;

  /// Back's "Discard" runs: the form closes itself, popping the top route.
  var _backDiscards = false;

  /// A tapped reminder's navigation discards the form, to replace it.
  var _replaced = false;

  /// The form has left and the call that removes its route (its pop, or
  /// the `go` that replaces it) hasn't run yet ([leaveAfterFrame]): a
  /// navigation pushed over the form now would be popped in its place
  /// (D05-1).
  var _routeGoing = false;

  late final FormGuard _registration = FormGuard(
    ask: _askToBeReplaced,
    discard: _discardToBeReplaced,
    kept: _keptByRegistry,
    busy: () => busy,
    closing: () => _routeGoing || (_backDiscards && !_closed),
    tellBusy: _tellBusy,
    holds: _holds,
  );

  /// Where the form is in its life.
  FormPhase get phase {
    if (_closed) return FormPhase.closed;
    if (_discarding) return FormPhase.discarding;
    if (_question != null) return FormPhase.asking;
    return _savePhase ?? FormPhase.editing;
  }

  /// Whether Save checks, writes or goes where it closes to: Back and a
  /// tapped reminder show "Saving…", and a pushed reminder is dropped.
  bool get busy => phase == FormPhase.checking || phase == FormPhase.writing;

  /// Whether Save may start: no save runs, and the form isn't discarding
  /// or closing.
  bool get canSave => _savePhase == null && !_discarding && !_closed;

  /// Whether the form's discard has begun: what comes back for the form
  /// afterwards (a photo prepared, a receipt added) is dropped too.
  bool get discardStarted => _discardRun != null;

  /// Whether the inputs differ from the snapshot now.
  bool get isChanged => _started && !_closed ? _read() : _changed;

  /// Whether Back may pop the route at once: the form is closing, or is
  /// open with no change and nothing running.
  bool get mayPop => _closed || (phase == FormPhase.editing && !isChanged);

  bool get _attached => _context?.mounted ?? false;

  /// Takes the snapshot and starts listening to the inputs; the guard does
  /// it when it is first built. Once only.
  void start() {
    if (_started) return;
    _started = true;
    final found = <Listenable>{};
    _snapshot = _resolve(_inputs(), found);
    _listen(found);
  }

  /// Reads the inputs again: what to listen to may have changed (an owner
  /// card added), and so may a value set with `setState`. The guard does it
  /// when the form rebuilds; it notifies no one, since the guard builds next.
  void refresh() {
    if (_started && !_closed) _read();
  }

  /// The guard is built: the session starts, and joins [guards] until
  /// [detach]. [context] asks the default question and shows "Saving…".
  void attach(BuildContext context, FormGuards guards) {
    start();
    _context = context;
    _guards = guards..register(this, _registration);
  }

  /// The guard is gone: the form has closed or been replaced.
  void detach() {
    _settleReplacing(replaced: true);
    _guards?.unregister(this);
    _guards = null;
    _context = null;
    _closed = true;
    _listen(const {});
  }

  /// The form is gone (its `dispose`, after the guard's [detach]): the
  /// session listens to nothing and tells no one anything more. A save
  /// still running goes no further (observation 6, QA Sprint 5 round 1).
  @override
  void dispose() {
    _closed = true;
    _listen(const {});
    super.dispose();
  }

  /// Read the inputs, listen to what they hold now, and note whether they
  /// differ from the snapshot.
  bool _read() {
    final found = <Listenable>{};
    final now = _resolve(_inputs(), found);
    _listen(found);
    return _changed = inputsChanged(_snapshot, now);
  }

  static Object? _resolve(Object? input, Set<Listenable> found) {
    switch (input) {
      case TextEditingController():
        found.add(input);
        return input.text;
      case FormInput(:final value, :final listenables):
        found.addAll(listenables);
        return _resolve(value, found);
      case ValueListenable<Object?>():
        found.add(input);
        return _resolve(input.value, found);
      case List<Object?>():
        return [for (final item in input) _resolve(item, found)];
      default:
        return input;
    }
  }

  void _listen(Set<Listenable> found) {
    for (final gone in _listening.difference(found)) {
      gone.removeListener(_inputsChanged);
    }
    for (final added in found.difference(_listening)) {
      added.addListener(_inputsChanged);
    }
    _listening = found;
  }

  void _inputsChanged() {
    if (_closed) return;
    final was = _changed;
    if (_read() != was) notifyListeners();
  }

  void _update(void Function() change) {
    change();
    if (!_closed || _attached) notifyListeners();
  }

  bool _holds() =>
      !_closed &&
      !_replaced &&
      (busy || _discarding || _question != null || isChanged);

  void _tellBusy() {
    final context = _context;
    if (busy && context != null && context.mounted) _notice.show(context);
  }

  Future<bool> _askShared() {
    if (_question case final showing?) return showing;
    final context = _context;
    final question = Future.sync(
      _ask ??
          () => context == null || !context.mounted
              ? Future.value(false)
              : askDiscardChanges(context),
    );
    _question = question;
    // Cleared before those waiting on the answer go on.
    question.whenComplete(() {
      if (identical(_question, question)) _update(() => _question = null);
    }).ignore();
    return question;
  }

  void _settleReplacing({required bool replaced}) {
    final replacing = _replacing;
    _replacing = null;
    if (replacing != null && !replacing.isCompleted) {
      replacing.complete(replaced);
    }
  }

  /// Runs the form's discard once. An error in it is reported and goes no
  /// further: the form still closes, or the navigation goes on (D42,
  /// observation 136).
  Future<void> _runDiscard() => _discardRun ??= () async {
    try {
      await _discard?.call();
    } catch (error, stack) {
      reportFormError(error, stack);
    }
  }();

  /// Back (the app bar's or the system's) while the route can't pop: the
  /// guard's. [close] closes the form once it may go.
  Future<void> back(Future<void> Function() close) async {
    switch (phase) {
      case FormPhase.closed || FormPhase.discarding:
        return;
      case FormPhase.checking || FormPhase.writing:
        _tellBusy();
        return;
      case FormPhase.editing || FormPhase.asking:
        break;
    }
    if (isChanged) {
      if (!await _askShared() || !_attached) return;
      // Save can't have started meanwhile: the dialog covered it.
      if (_closed || busy) return;
      _update(() => _discarding = true);
      // A tapped reminder shared the question (D04-12): its navigation
      // replaces the form and drops what it holds, so Back neither discards
      // nor closes, which would undo that navigation. Back goes on only if
      // the navigation is dropped (a form under this one kept its changes).
      final replacing = _replacing;
      if (replacing != null) {
        _backWaits = true;
        try {
          if (await replacing.future || !_attached) return;
        } finally {
          _backWaits = false;
        }
      }
      _backDiscards = true;
      await _runDiscard();
      if (!_attached) return;
    }
    await _leaving(close);
  }

  /// Closes after Back: the route pops once the frame lets it (until then
  /// the guard's `PopScope` holds it), and the form closes itself until
  /// then (D05-1).
  Future<void> _leaving(Future<void> Function() close) =>
      leaveAfterFrame(close);

  /// The form leaves: it saved, or "Delete" was chosen. From now on Back
  /// pops at once and the registry doesn't count it. Call it in the same
  /// step as the pop or `go` that removes the form's route, with no wait
  /// between them (D05-1): a form that waits first uses [leaveAfterFrame].
  void leave() {
    if (_closed) return;
    _update(() => _closed = true);
  }

  /// The form leaves ([leave]) and, after the next frame, [go] removes its
  /// route (pops it, or goes where the form closes to). Until [go] has run,
  /// the form closes itself ([FormGuard.closing]): a navigation pushed
  /// over it is dropped, since the pop would close that instead (D05-1,
  /// S04-47 AC1, AC4); one that replaces the stack goes on, and then [go]
  /// doesn't run, as the form's route has gone.
  ///
  /// Rule (D05-1): a form is counted as busy, or as closing itself, until
  /// the call that removes its route; never left before a wait.
  Future<void> leaveAfterFrame(FutureOr<void> Function() go) async {
    if (_routeGoing) return;
    _routeGoing = true;
    try {
      leave();
      await WidgetsBinding.instance.endOfFrame;
      if (!_attached || !_routeActive) return;
      await go();
    } finally {
      _routeGoing = false;
    }
  }

  /// Whether the form's route is still on its navigator: a navigation that
  /// replaced the stack removes it.
  bool get _routeActive {
    final context = _context;
    return context != null &&
        context.mounted &&
        (ModalRoute.isActiveOf(context) ?? true);
  }

  /// The registry's question (S04-19 AC5): may navigation replace the form?
  Future<bool> _askToBeReplaced() async {
    if (!_attached || _closed || _discarding) return true;
    if (busy) return false;
    if (!isChanged) return true;
    _replacing ??= Completer<bool>();
    final discard = await _askShared();
    // Save can't have started meanwhile: the dialog covered it.
    final mayReplace = discard && _attached && !busy;
    if (mayReplace) {
      _update(() => _discarding = true);
    } else {
      _settleReplacing(replaced: false);
    }
    return mayReplace;
  }

  /// The registry's navigation goes on: the form drops what it holds and
  /// waits to be replaced.
  Future<void> _discardToBeReplaced() async {
    if (_closed) return;
    _replaced = true;
    if (!_discarding) _update(() => _discarding = true);
    await _runDiscard();
  }

  /// The registry's navigation was dropped after asking this form ("Keep
  /// editing" here or under it, or a question that threw). A Back that
  /// shared the question goes on; else the form is as it was. No discard
  /// has run then (D42).
  void _keptByRegistry() {
    final backWaits = _backWaits;
    _settleReplacing(replaced: false);
    if (!backWaits && _discarding && _discardRun == null) {
      _update(() => _discarding = false);
    }
  }

  /// Save, in phases (D42).
  ///
  /// - [check] (busy): checks the fields; false ends the save there.
  /// - [confirm] (optional; not busy): a question before the write; false
  ///   ends the save. While it shows, Back and a tapped reminder ask
  ///   "Discard changes?", and after "Discard" nothing is written.
  /// - [write] (busy): the write, and any wait it starts first. A refusal
  ///   ([isWriteRefusal]) shows [refused] and calls [onRefused]; the form
  ///   stays with its values and Save can be tapped again. A refusal after
  ///   the form has gone shows nothing. Any other error goes on.
  /// - [done] (busy) with what [write] returned: where the form goes. It
  ///   calls [leave] just before it pops or goes; the form has left when it
  ///   ends, even with an error.
  ///
  /// One save at a time, and none while discarding or closing. Each step
  /// goes on only while this save is still the form's.
  Future<void> save<T>({
    FutureOr<bool> Function()? check,
    Future<bool> Function()? confirm,
    required Future<T> Function() write,
    required String refused,
    VoidCallback? onRefused,
    required FutureOr<void> Function(T saved) done,
  }) async {
    if (!canSave || phase != FormPhase.editing) return;
    final run = ++_run;
    final context = _context;
    final messenger = context == null || !context.mounted
        ? null
        : ScaffoldMessenger.maybeOf(context);
    bool current() => _run == run && _attached && !_closed && !_discarding;
    _update(() => _savePhase = FormPhase.checking);
    try {
      if (check != null && !await check()) return;
      if (!current()) return;
      if (confirm != null) {
        _update(() => _savePhase = FormPhase.asking);
        final yes = await confirm();
        // A question over Save's own is answered first.
        for (var shows = _question; shows != null; shows = _question) {
          try {
            await shows;
          } on Object {
            // The registry was told; the save looks again.
          }
        }
        if (!yes || !current()) return;
      }
      _update(() => _savePhase = FormPhase.writing);
      final T saved;
      try {
        saved = await write();
      } catch (error) {
        if (!isWriteRefusal(error)) rethrow;
        // A refusal that answers after the form has gone shows nothing
        // (D48, S06-9 AC6): the messenger is the app's, and would show it
        // over whatever replaced the form.
        if (!current()) return;
        messenger?.showSnackBar(SnackBar(content: Text(refused)));
        onRefused?.call();
        return;
      }
      if (!current()) return;
      try {
        await done(saved);
      } finally {
        leave();
      }
    } finally {
      // The save has ended: "Saving…" has nothing more to say, and a
      // failure's message shows at once (S04-25 AC4).
      _notice.hide();
      if (_run == run && !_closed) _update(() => _savePhase = null);
    }
  }
}
