import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A form with changes, as the registry knows it (D31, S04-19 AC4). A
/// guarded form's `FormSession` gives one for its whole life, reading its
/// own state (D42, S05-19); a surface that isn't a form (an edit on the
/// map, S04-33) gives one while it has a change.
final class FormGuard {
  const FormGuard({
    required this.ask,
    this.discard,
    this.kept,
    this.busy,
    this.closing,
    this.tellBusy,
    this.holds,
  });

  /// Asks the user whether the form's changes may be dropped: "Discard
  /// changes?" or the form's own question. True for "Discard"; false for
  /// "Keep editing".
  final Future<bool> Function() ask;

  /// Drops what the form holds that isn't saved (new photos' files, for
  /// example) just before navigation replaces it. Nothing is written. It
  /// is cleanup (D42): if it throws, the error is reported and the
  /// navigation goes on; what it leaves is swept (D3).
  final Future<void> Function()? discard;

  /// Told when the form was asked but the navigation was dropped, because
  /// it or a form under it answered "Keep editing", or a question threw
  /// (observation 70). A Back that shared the question goes on then
  /// (D04-12). Never told after its [discard] ran: once every form has
  /// answered "Discard", the navigation always goes on (D42).
  final void Function()? kept;

  /// Whether the form's Save runs now (S04-25 AC6, S04-47). A pure query:
  /// it shows nothing (D42, observation 111). Null is never busy.
  final bool Function()? busy;

  /// Whether the form closes itself now, by popping the top route: Back's
  /// "Discard" runs (S04-47 AC4), or the form has left and its route hasn't
  /// gone yet (D05-1). A navigation pushed over it is dropped with no
  /// message; one that replaces the stack goes on. Read for every
  /// registered form, whether it counts ([holds]) or not. A pure query.
  /// Null never closes itself.
  final bool Function()? closing;

  /// Says why a navigation was dropped while [busy] ("Saving…"). Shown
  /// once while it shows.
  final void Function()? tellBusy;

  /// Whether the form has anything to lose now: a change, or a Save that
  /// runs. Only such a form is asked, counted or busy. Null: always, while
  /// registered.
  final bool Function()? holds;
}

/// Reports [error], from a form's discard or its "kept", so it is seen once
/// while the navigation or the form goes on (D42).
void reportFormError(Object error, StackTrace stack) {
  FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'form guards',
      context: ErrorDescription("while a form's changes were dropped"),
    ),
  );
}

/// The forms that are open with a change, or whose Save runs (D31,
/// S04-19 AC4, S04-25 AC6).
///
/// A guarded form's session registers when the form opens and unregisters
/// when it closes, so the registry holds the forms in the order they
/// opened: the order they are on screen (D42, review section 8). What it
/// answers reads each form's state now ([FormGuard.holds]): a form counts
/// only while it has a change or its Save runs.
///
/// Navigation that replaces the stack (a notification's Home route) asks
/// them first with [mayReplaceStack]. Navigation pushed over the open
/// screen (a notification's other routes) asks nothing, but is dropped
/// while a form's Save runs, or while a form closes itself after "Discard"
/// ([mayPush], then [tellSaving]; S04-47): the form closes by popping the
/// top route, which would then be the pushed one. A surface that isn't a form (an edit on the
/// map) registers with [register] while it has a change and unregisters
/// with [unregister].
class FormGuards {
  final _open = <Object, FormGuard>{};

  /// The registered forms that count now, the last registered first.
  List<FormGuard> get _counting => [
    for (final guard in _open.values.toList().reversed)
      if (guard.holds?.call() ?? true) guard,
  ];

  /// Whether any form has a change or a Save running.
  bool get hasChanges => _counting.isNotEmpty;

  /// Whether [owner] is registered and counts now (a change, or a Save
  /// running).
  bool isRegistered(Object owner) {
    final guard = _open[owner];
    return guard != null && (guard.holds?.call() ?? true);
  }

  /// How many forms have a change or a Save running.
  int get count => _counting.length;

  /// Registers [owner] (a form's session, say) with [guard], or replaces its
  /// guard, keeping its place. A form registered again after it was
  /// removed is asked first.
  void register(Object owner, FormGuard guard) => _open[owner] = guard;

  /// Removes [owner]; nothing happens when it isn't registered.
  void unregister(Object owner) => _open.remove(owner);

  /// Whether a registered form's Save runs ([FormGuard.busy]). A pure
  /// query: nothing shows, however often it is asked (D42, observation
  /// 111).
  bool get isSaving => _busy != null;

  FormGuard? get _busy {
    for (final guard in _counting) {
      if (guard.busy?.call() ?? false) return guard;
    }
    return null;
  }

  /// Whether navigation may be pushed over the open forms now: not while a
  /// form's Save runs ([isSaving]), nor while a form closes itself
  /// ([FormGuard.closing]: after "Discard", or after it has left and before
  /// its route has gone), since either pops the top route when it ends
  /// (S04-47 AC1, AC4, D05-1). A form that closes itself counts here even
  /// when it no longer counts anywhere else. A pure query, like [isSaving].
  bool get mayPush =>
      !isSaving && !_open.values.any((guard) => guard.closing?.call() ?? false);

  /// A navigation is dropped because a Save runs: the busy form (the top
  /// one, when more than one) says why, "Saving…" (S04-47, S04-34 AC10).
  /// Nothing when no Save runs.
  void tellSaving() => _busy?.tellBusy?.call();

  /// Asks every registered form that counts, the top first, whether its
  /// changes may be dropped.
  ///
  /// - While a form's Save runs, no form is asked: the busy form says why
  ///   ([tellSaving]) and this is false (S04-25 AC6).
  /// - At the first "Keep editing" it stops, nothing is dropped, each form
  ///   asked so far is told ([FormGuard.kept]) and this is false: the
  ///   caller drops what it was about to do (D04-12).
  /// - When a question throws, the forms asked so far (that one too) are
  ///   told they were kept, and the error is rethrown: the navigation is
  ///   dropped (observation 70).
  /// - With every answer "Discard", each form drops what it holds and this
  ///   is true: the caller goes on. A discard that throws doesn't stop the
  ///   others or the navigation; its error is reported (D42, which reverses
  ///   S04-35 AC13).
  ///
  /// With no form counting, true at once.
  Future<bool> mayReplaceStack() async {
    final busy = _busy;
    if (busy != null) {
      busy.tellBusy?.call();
      return false;
    }
    final guards = _counting;
    final asked = <FormGuard>[];
    void tellKept() {
      for (final guard in asked) {
        try {
          guard.kept?.call();
        } catch (error, stack) {
          // Each form asked is told, whatever another does (observation
          // 135).
          reportFormError(error, stack);
        }
      }
    }

    try {
      for (final guard in guards) {
        asked.add(guard);
        if (!await guard.ask()) {
          tellKept();
          return false;
        }
      }
    } catch (_) {
      tellKept();
      rethrow;
    }
    for (final guard in guards) {
      try {
        await guard.discard?.call();
      } catch (error, stack) {
        reportFormError(error, stack);
      }
    }
    return true;
  }
}

/// The open forms with a change, or whose Save runs (S04-19 AC4, S04-25
/// AC6).
final formGuardsProvider = Provider<FormGuards>((ref) => FormGuards());
