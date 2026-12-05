import 'dart:async';

import 'package:flutter/services.dart' show SystemNavigator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/form_guards.dart';
import '../domain/form_changes.dart';

/// Asks "Discard changes?" (S04-19 AC2), or [title] for a form with its
/// own (S04-33's "Discard changes to this shape?"). True for "Discard";
/// "Keep editing", system back and a tap outside are false.
Future<bool> askDiscardChanges(
  BuildContext context, {
  String title = DiscardTexts.title,
}) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: const Text(DiscardTexts.text),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(DiscardTexts.keepEditing),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(DiscardTexts.discard),
        ),
      ],
    ),
  );
  return discard ?? false;
}

/// Asks before a form drops what the user changed (D31, S04-19 AC2, AC4).
///
/// Wrap a form's page (its `Scaffold`) in it. [inputs] returns the form's
/// raw inputs now (see `inputsChanged`): the snapshot is taken when the
/// guard is first built, so build it once the form's values are filled in
/// (an edit's, once loaded). The form is "changed" while they differ.
///
/// - Unchanged, the app bar's back and system back close the form at once.
/// - Changed, both ask: [ask], else "Discard changes?". "Keep editing"
///   leaves everything as it was. "Discard" runs [discard], then [close]
///   (by default, the route pops). Nothing is written.
/// - While changed, or while [busy], the form is registered in
///   [formGuardsProvider], so a notification's Home route asks it first
///   (AC5; S04-25 AC6 widened AC4's "only while it has a change").
/// - With [leaving] (the form saved and is closing), nothing asks and it
///   isn't registered: Save never asks.
/// - With [busy] (Save waits), Back is refused with no dialog and calls
///   [onBusy]; a notification's Home route is refused the same way, changed
///   or not, so a save that waits is never lost to it (S04-25 AC6), and so
///   is a notification's pushed route, which the form's close would pop
///   (S04-47).
/// - When a notification's Home route ran [discard] and was then dropped
///   (a form under this one whose own discard threw, S04-35 AC13), the
///   guard is usable again and [onKept] lets the form undo what [discard]
///   set, so the form is usable again too (D04-19).
///
/// Text fields change without the form rebuilding, so give their
/// controllers as [listenable]; anything else that changes [inputs] must
/// rebuild the form (`setState`).
class DiscardGuard extends ConsumerStatefulWidget {
  const DiscardGuard({
    super.key,
    required this.inputs,
    this.listenable,
    this.leaving = false,
    this.busy = false,
    this.onBusy,
    this.ask,
    this.discard,
    this.onKept,
    this.close,
    required this.child,
  });

  /// The form's raw inputs now: texts as typed and selections.
  final Object? Function() inputs;

  /// Notifies when [inputs] may have changed without a rebuild: the text
  /// fields' controllers, for example (`Listenable.merge`).
  final Listenable? listenable;

  /// The form is closing after Save: it pops with no question.
  final bool leaving;

  /// Save waits: Back does nothing but call [onBusy], and the form is
  /// registered, changed or not (S04-25 AC6).
  final bool busy;

  /// Called when Back or a notification is refused while [busy].
  final VoidCallback? onBusy;

  /// The form's own question, true for "Discard" (the entry form's
  /// "Discard 3 new photos?"); else "Discard changes?".
  final Future<bool> Function()? ask;

  /// Drops what the form holds that isn't saved, after "Discard" and
  /// before the form closes or is replaced.
  final Future<void> Function()? discard;

  /// Told when navigation that replaces the stack ran [discard] (or it
  /// threw) and was then dropped: a form under this one whose own discard
  /// threw (S04-35 AC13). The form undoes what [discard] set that would
  /// keep it from being used (its own "discarding", lookups it stopped),
  /// so it is usable again with its values; what [discard] deleted stays
  /// deleted and must not show as present (D04-19). Not told after Back's
  /// own "Discard", or when [discard] never ran.
  final VoidCallback? onKept;

  /// Closes the form after "Discard". By default the route pops.
  final FutureOr<void> Function()? close;

  final Widget child;

  @override
  ConsumerState<DiscardGuard> createState() => _DiscardGuardState();
}

class _DiscardGuardState extends ConsumerState<DiscardGuard> {
  late final Object? _snapshot;
  late final FormGuards _guards;
  late final FormGuard _registration = FormGuard(
    ask: _askToBeReplaced,
    discard: _discardToBeReplaced,
    kept: _keptByRegistry,
    busy: _busyToBePushedOver,
  );

  /// Whether the inputs differed from the snapshot at the last check.
  var _changed = false;

  /// "Discard" was chosen and [DiscardGuard.discard] runs.
  var _discarding = false;

  /// The registry's navigation set [_discarding] ([_discardToBeReplaced]):
  /// the form waits to be replaced, or to be told it was kept.
  var _discardingToBeReplaced = false;

  /// The form is closing after "Discard" (or Back on an unchanged form
  /// whose last check was stale): it pops with no question.
  var _left = false;

  /// The question showing, shared by Back and a notification that come
  /// while it shows, so the user sees one dialog.
  Future<bool>? _asking;

  /// Set while navigation that replaces the stack (a tapped reminder) has
  /// asked this form and not yet gone on or been dropped; completes with
  /// whether it replaced the form (D04-12): true when the form goes (it is
  /// disposed), false when the registry tells it it was kept.
  Completer<bool>? _replacing;

  void _settleReplacing({required bool replaced}) {
    final replacing = _replacing;
    _replacing = null;
    if (replacing != null && !replacing.isCompleted) {
      replacing.complete(replaced);
    }
  }

  @override
  void initState() {
    super.initState();
    _snapshot = widget.inputs();
    _guards = ref.read(formGuardsProvider);
    widget.listenable?.addListener(_inputsChanged);
  }

  @override
  void didUpdateWidget(DiscardGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable?.removeListener(_inputsChanged);
      widget.listenable?.addListener(_inputsChanged);
    }
  }

  @override
  void dispose() {
    _settleReplacing(replaced: true);
    widget.listenable?.removeListener(_inputsChanged);
    _guards.unregister(this);
    super.dispose();
  }

  bool _isChanged() => inputsChanged(_snapshot, widget.inputs());

  void _inputsChanged() {
    if (!mounted) return;
    if (_isChanged() != _changed) setState(() {});
  }

  /// Checks the inputs, and registers the form while it has a change that
  /// can still be lost, or while Save waits (changed or not), so that
  /// navigation replacing the stack is refused rather than losing the save
  /// (S04-25 AC6, observation 58). The guard is rebuilt when [busy]
  /// changes, so this runs then.
  void _check() {
    _changed = _isChanged();
    if ((_changed || widget.busy) && !widget.leaving && !_left) {
      _guards.register(this, _registration);
    } else {
      _guards.unregister(this);
    }
  }

  Future<bool> _ask() => _asking ??= () async {
    try {
      return await (widget.ask ?? () => askDiscardChanges(context))();
    } finally {
      _asking = null;
    }
  }();

  /// Back (the app bar's or the system's) while the form can't pop.
  Future<void> _back() async {
    if (_discarding || _left || widget.leaving) return;
    if (widget.busy) {
      widget.onBusy?.call();
      return;
    }
    if (_isChanged()) {
      if (!await _ask() || !mounted) return;
      // A tapped reminder shared the question (D04-12): its navigation
      // replaces the form and drops what it holds, so Back neither discards
      // nor closes, which would undo that navigation. Back goes on only if
      // the navigation is dropped (a form under this one kept its changes).
      final replacing = _replacing;
      if (replacing != null) {
        if (await replacing.future || !mounted) return;
        // Kept after the registry's discard ran: the form, told so
        // ([DiscardGuard.onKept]), rebuilds with what it undid (its own
        // `busy`, D04-19) before Back goes on with it.
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
      }
      // Save can't have started meanwhile: the dialog covered it.
      if (_discarding || _left || widget.leaving || widget.busy) return;
      setState(() => _discarding = true);
      try {
        await widget.discard?.call();
      } finally {
        if (mounted) setState(() => _discarding = false);
      }
      if (!mounted) return;
    }
    // The route pops once the frame lets it: until then PopScope holds it.
    setState(() => _left = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final close = widget.close;
    if (close != null) {
      await close();
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      unawaited(SystemNavigator.pop());
    }
  }

  /// The registry's question (AC5): may navigation replace the form?
  Future<bool> _askToBeReplaced() async {
    if (!mounted || _discarding || _left || widget.leaving) return true;
    if (widget.busy) {
      widget.onBusy?.call();
      return false;
    }
    if (!_isChanged()) return true;
    _replacing ??= Completer<bool>();
    final discard = await _ask();
    // Save can't have started meanwhile: the dialog covered it.
    final mayReplace = discard && mounted && !widget.busy;
    if (!mayReplace) _settleReplacing(replaced: false);
    return mayReplace;
  }

  /// The registry's other question (S04-47): may navigation be pushed over
  /// the form? Not while [DiscardGuard.busy]: the form says so
  /// ([DiscardGuard.onBusy]) and the push is dropped, since the form's
  /// close pops the top route. A change alone never refuses it, and
  /// nothing is asked (S04-19 AC5).
  bool _busyToBePushedOver() {
    if (!mounted || !widget.busy) return false;
    widget.onBusy?.call();
    return true;
  }

  /// The registry's navigation goes on: the form drops what it holds and
  /// waits to be replaced. A Back that shared the question keeps waiting
  /// until then, or until the navigation is dropped after all
  /// ([_keptByRegistry]): a form under this one whose own discard throws
  /// drops it (S04-35 AC13).
  Future<void> _discardToBeReplaced() async {
    if (!mounted || _discarding || _left || widget.leaving) return;
    _discarding = true;
    _discardingToBeReplaced = true;
    _guards.unregister(this);
    await widget.discard?.call();
  }

  /// The registry's navigation was dropped after asking this form ("Keep
  /// editing" here or under it, a question that threw, or a discard that
  /// threw, S04-35 AC13): a Back that shared the question goes on, and a
  /// form the registry was discarding is usable again: no longer
  /// discarding, the form told ([DiscardGuard.onKept], D04-19), registered
  /// again while it has a change (`_check`), and Back asks again.
  void _keptByRegistry() {
    try {
      if (_discardingToBeReplaced) {
        _discardingToBeReplaced = false;
        _discarding = false;
        if (mounted) {
          widget.onKept?.call();
          setState(() {});
        }
      }
    } finally {
      _settleReplacing(replaced: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    _check();
    return PopScope(
      canPop:
          _left ||
          widget.leaving ||
          (!_discarding && !widget.busy && !_changed),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: widget.child,
    );
  }
}
