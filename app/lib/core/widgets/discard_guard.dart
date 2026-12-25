import 'dart:async';

import 'package:flutter/services.dart' show SystemNavigator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/form_guards.dart';
import '../domain/form_changes.dart';
import 'form_session.dart';
import 'destructive.dart';

export 'form_session.dart';

/// Asks before a form drops what the user changed (D31, S04-19 AC2, AC4),
/// reading the form's [session] (D42, S05-19).
///
/// Wrap a form's page (its `Scaffold`) in it. The session's snapshot is
/// taken when the guard is first built, so build it once the form's values
/// are filled in (an edit's, once loaded).
///
/// - Unchanged, the app bar's back and system back close the form at once.
/// - Changed, both ask: the form's question, else "Discard changes?".
///   "Keep editing" leaves everything as it was. "Discard" runs the form's
///   discard, then [close] (by default, the route pops). Nothing is
///   written.
/// - While Save runs, Back shows "Saving…" and the form stays (S04-25,
///   S04-34 AC10); once the form has saved, Back pops at once.
/// - The guard joins the session to [formGuardsProvider] while it is
///   mounted, so a notification's Home route asks the form first (AC5).
class DiscardGuard extends ConsumerStatefulWidget {
  const DiscardGuard({
    super.key,
    required this.session,
    this.close,
    required this.child,
  });

  /// The form's one session: its inputs, question, discard and Save.
  final FormSession session;

  /// Closes the form after "Discard". By default the route pops.
  final FutureOr<void> Function()? close;

  final Widget child;

  @override
  ConsumerState<DiscardGuard> createState() => _DiscardGuardState();
}

class _DiscardGuardState extends ConsumerState<DiscardGuard> {
  @override
  void initState() {
    super.initState();
    widget.session
      ..attach(context, ref.read(formGuardsProvider))
      ..addListener(_sessionChanged);
  }

  @override
  void didUpdateWidget(DiscardGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.session, widget.session)) {
      oldWidget.session
        ..removeListener(_sessionChanged)
        ..detach();
      widget.session
        ..attach(context, ref.read(formGuardsProvider))
        ..addListener(_sessionChanged);
    }
    // The form rebuilt: a value set with `setState` may have changed, and
    // so may what the inputs hold to listen to.
    widget.session.refresh();
  }

  @override
  void dispose() {
    widget.session
      ..removeListener(_sessionChanged)
      ..detach();
    super.dispose();
  }

  void _sessionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _close() async {
    final close = widget.close;
    if (close != null) {
      await close();
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      unawaited(SystemNavigator.pop());
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.session.mayPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(widget.session.back(_close));
      },
      child: widget.child,
    );
  }
}

/// Asks "Discard changes?" (S04-19 AC2), or [title] for a form with its
/// own (S04-33's "Discard changes to this shape?"), saying [text]. True for
/// "Discard";
/// "Keep editing", system back and a tap outside are false.
Future<bool> askDiscardChanges(
  BuildContext context, {
  String title = DiscardTexts.title,
  String text = DiscardTexts.text,
}) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(DiscardTexts.keepEditing),
        ),
        TextButton(
          style: destructiveTextStyle(context),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(DiscardTexts.discard),
        ),
      ],
    ),
  );
  return discard ?? false;
}
