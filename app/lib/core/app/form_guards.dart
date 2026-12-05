import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A form with changes, as the registry knows it (D31, S04-19 AC4).
final class FormGuard {
  const FormGuard({required this.ask, this.discard, this.kept});

  /// Asks the user whether the form's changes may be dropped: "Discard
  /// changes?" or the form's own question. True for "Discard"; false for
  /// "Keep editing", or when the form can't be left now (Save waits).
  final Future<bool> Function() ask;

  /// Drops what the form holds that isn't saved (new photos' files, for
  /// example) just before navigation replaces it. Nothing is written.
  final Future<void> Function()? discard;

  /// Told when the form was asked but the navigation was dropped anyway,
  /// because it or a form under it answered "Keep editing", or a question
  /// threw (D04-12: a Back that shared the question goes on then;
  /// observation 70).
  final void Function()? kept;
}

/// The forms that are open with a change (D31, S04-19 AC4), or whose Save
/// waits (S04-25 AC6).
///
/// A guarded form is registered only while it has a change or its Save
/// waits: once it closes, saves, or is back to its snapshot with no save
/// waiting, it isn't. Navigation that
/// replaces the stack (a notification's Home route) asks them first with
/// [mayReplaceStack]. `DiscardGuard` registers a form; a surface that isn't
/// a form (an edit on the map) registers with [register] and [unregister].
class FormGuards {
  final _open = <Object, FormGuard>{};

  /// Whether any form has a change or a Save waiting.
  bool get hasChanges => _open.isNotEmpty;

  /// Whether [owner] is registered.
  bool isRegistered(Object owner) => _open.containsKey(owner);

  /// How many forms have a change.
  int get count => _open.length;

  /// Registers [owner] (a form's state, say) with [guard], or replaces its
  /// guard, keeping its place. A form registered again after it was
  /// removed is asked first.
  void register(Object owner, FormGuard guard) => _open[owner] = guard;

  /// Removes [owner]; nothing happens when it isn't registered.
  void unregister(Object owner) => _open.remove(owner);

  /// Asks every registered form, the last registered first, whether its
  /// changes may be dropped. With every answer "Discard", each drops what
  /// it holds and this is true: the caller goes on. At the first "Keep
  /// editing" it stops, nothing is dropped, each form asked so far is
  /// told ([FormGuard.kept]) and this is false: the caller drops what it
  /// was about to do. With no form registered, true at once.
  ///
  /// When a question throws, the forms asked so far (that one too) are
  /// told they were kept, so none stays waiting, and the error is
  /// rethrown: the navigation is dropped (observation 70).
  Future<bool> mayReplaceStack() async {
    final guards = _open.values.toList().reversed.toList();
    final asked = <FormGuard>[];
    void tellKept() {
      for (final kept in asked) {
        kept.kept?.call();
      }
    }

    var everyDiscard = true;
    try {
      for (final guard in guards) {
        asked.add(guard);
        if (!await guard.ask()) {
          everyDiscard = false;
          break;
        }
      }
    } catch (_) {
      tellKept();
      rethrow;
    }
    if (!everyDiscard) {
      tellKept();
      return false;
    }
    for (final guard in guards) {
      await guard.discard?.call();
    }
    return true;
  }
}

/// The open forms with a change, or whose Save waits (S04-19 AC4, S04-25
/// AC6).
final formGuardsProvider = Provider<FormGuards>((ref) => FormGuards());
