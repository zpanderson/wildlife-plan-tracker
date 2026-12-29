import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show ScaffoldMessengerState;

import '../../../core/app/app_routes.dart';
import '../../../core/data/entry_service.dart';
import '../../../core/widgets/entry_tile.dart' show offerUndoOfDelete;

/// Puts [location], a screen that goes on with an entry just saved, in the
/// place of the form on top of [router]'s stack (S07-9 AC1, S17-5): the
/// form goes, with the "Log work" steps under it ("Pick a practice",
/// "Unplanned work"), and the screen opens on the one under them, so Back
/// returns to where "Log work" was tapped (or to the entry's Entry screen,
/// under its "Edit entry"). A form with nothing under it (opened by a
/// notification) is replaced.
void replaceFormWith(GoRouter router, String location) {
  if (!router.canPop()) {
    unawaited(router.pushReplacement<void>(location));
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
  unawaited(router.push<void>(location));
}

/// Leaves the screen on top of [router]'s stack for the Entry screen of
/// [entryId] (S17-6): back to it when it is the screen underneath, else in
/// this screen's place, where deleting the entry offers "Undo" in
/// [messenger].
void leaveForEntry(
  GoRouter router,
  String entryId, {
  required ScaffoldMessengerState messenger,
  required EntryService entries,
}) {
  final entry = AppRoutes.entry(entryId);
  final matches = router.routerDelegate.currentConfiguration.matches;
  final under = matches.length < 2 ? null : matches[matches.length - 2];
  if (under?.matchedLocation == entry && router.canPop()) {
    router.pop();
    return;
  }
  unawaited(
    router
        .pushReplacement<Object?>(entry)
        .then((result) => offerUndoOfDelete(messenger, entries, result)),
  );
}
