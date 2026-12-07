import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/local_settings_repository.dart';
import '../data/watch_providers.dart';
import 'form_guards.dart';
import 'map_overview.dart';

/// The property Home shows (USR-2): the one `lastPropertyId` points to, or
/// the first by name when it points nowhere (S01-7 AC10). Null when there
/// are no properties.
Property? pickCurrentProperty(List<Property> properties, String? lastId) {
  for (final property in properties) {
    if (property.id == lastId) return property;
  }
  return properties.isEmpty ? null : properties.first;
}

/// The current property, from the property list and `lastPropertyId`.
final currentPropertyProvider = Provider<AsyncValue<Property?>>((ref) {
  final properties = ref.watch(propertiesProvider);
  final lastId = ref.watch(lastPropertyIdProvider);
  if (properties case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (lastId case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (!properties.hasValue || !lastId.hasValue) return const AsyncLoading();
  return AsyncData(pickCurrentProperty(properties.requireValue, lastId.value));
});

/// The current property's id, or null while loading or with no properties.
final currentPropertyIdProvider = Provider<String?>(
  (ref) => ref.watch(currentPropertyProvider).value?.id,
);

/// The one way a property is chosen (D25, D28; overview design 4.1,
/// finding V1). [select] is the only writer of `lastPropertyId` in the
/// app (S04-14 AC1): every picker, route and save that makes a property
/// current goes through it, whether it holds a `WidgetRef`
/// ([selectCurrentProperty]) or a `Ref` (the router's `/home?propertyId=`).
class CurrentPropertySelector {
  CurrentPropertySelector({
    required this._settings,
    required this._endOverview,
    this._readBack,
    this._tools,
  });

  final LocalSettingsRepository _settings;

  /// The map's tools, asked before another property becomes current (D43,
  /// S05-20); null asks nothing.
  final ToolGuards? _tools;

  /// Gives what ends the Map tab's overview. [select] asks for it once,
  /// before the write, so ending the overview never goes through anything
  /// disposed while the write or the read-back waits (S04-16 AC9). The
  /// app's ends it only while the overview's notifier is mounted, so it
  /// does nothing once the whole scope is disposed (S04-35 AC14).
  final void Function() Function() _endOverview;

  /// Completes once the app reads the stored choice back, so the current
  /// property is the one chosen (null: at once). It completes at once, or
  /// early, when the selector's provider is disposed (S04-16 AC9).
  final Future<void> Function(String id)? _readBack;

  /// Makes the property [id] the current one, remembered across restarts
  /// in `lastPropertyId` (S01-7 AC5, AC7, AC8), and then ends the Map
  /// tab's overview (D28).
  ///
  /// The overview ends explicitly, never because the id changed: choosing
  /// the property that is already current changes no provider, and still
  /// ends it (S04-14 AC4). It ends once `lastPropertyIdProvider` reads
  /// [id] back, not as soon as the write returns: on a phone drift answers
  /// its watches from another isolate, and the Map tab would otherwise
  /// draw the property that was current for a few frames on the way to
  /// the chosen one (S04-14's reading 5, QA observation 63; S04-15). A
  /// write that fails leaves the overview on.
  ///
  /// The selector's provider may be rebuilt while this runs (its settings
  /// provider changes when a restore reopens the database). Then [select]
  /// still writes first and ends the overview, with no exception, and
  /// doesn't wait for good: rebuilt during the write, it skips the
  /// read-back; rebuilt during the read-back, it stops waiting when the old
  /// selector is disposed (S04-16 AC9, QA observations 64 and 71). When
  /// the whole scope is disposed meanwhile (the app closing), it returns
  /// with no exception and ends nothing; a write that fails still throws
  /// its own error (S04-35 AC14, QA observation 80).
  ///
  /// Before anything else, a map tool on another property than [id] that
  /// holds unsaved work asks first, whoever called ([askBefore]; D43,
  /// S05-20 AC1). "Keep editing" drops the change: nothing is written, the
  /// overview stays as it is, and this is false, so the caller leaves the
  /// current property, the tool and the Map tab as they were (AC2). Every
  /// other way it is true. A save that called it has already saved what it
  /// saved, whatever the answer (the analyst's assumption, Q213).
  Future<bool> select(String id) async {
    final endOverview = _endOverview();
    if (askBefore(id) case final asking? when !await asking) return false;
    await _settings.setValue(SettingKeys.lastPropertyId, id);
    await _readBack?.call(id);
    endOverview();
    return true;
  }

  /// Asks the map's tools that making [id] current would end with unsaved
  /// work (D43, S05-20 AC1): true for "Discard", each tool having ended
  /// with nothing written, false for "Keep editing". Null when there is
  /// nothing to ask: no tool holds unsaved work, or the tools run on [id]
  /// itself (AC4, AC5). [select] asks it first; a navigation that asks
  /// other things before it changes the property (a tapped reminder's
  /// forms, D31) asks it in its own order, and [select] then finds nothing
  /// left to ask (AC7).
  Future<bool>? askBefore(String id) => _tools?.askBefore(id);
}

/// Completes when `lastPropertyIdProvider` reads [id], or reads another id
/// than it did when asked (a later choice came first), or fails, or when
/// [stopped] completes (the selector's provider was disposed, S04-16 AC9),
/// so [CurrentPropertySelector.select] never waits for good.
Future<void> _lastPropertyIdReads(Ref ref, String id, Future<void> stopped) {
  final done = Completer<void>();
  var seen = false;
  String? first;
  final subscription = ref.listen<AsyncValue<String?>>(lastPropertyIdProvider, (
    _,
    next,
  ) {
    if (done.isCompleted) return;
    if (next.hasError) return done.complete();
    if (!next.hasValue) return;
    final value = next.value;
    if (!seen) {
      seen = true;
      first = value;
    }
    if (value == id || value != first) done.complete();
  }, fireImmediately: true);
  unawaited(
    stopped.then((_) {
      if (!done.isCompleted) done.complete();
    }),
  );
  return done.future.whenComplete(subscription.close);
}

/// The app's [CurrentPropertySelector].
///
/// Its read-backs end when it is disposed (S04-16 AC9): Riverpod closes a
/// disposed provider's listeners, so a wait still listening would never
/// end. A read-back asked for after that (the write returned after the
/// rebuild) doesn't wait at all.
final currentPropertySelectorProvider = Provider<CurrentPropertySelector>((
  ref,
) {
  final disposed = Completer<void>();
  ref.onDispose(disposed.complete);
  return CurrentPropertySelector(
    settings: ref.watch(localSettingsRepositoryProvider),
    // The overview's flag doesn't depend on the database, so its notifier,
    // read before the write, outlives a rebuild of this provider. Its ender
    // does nothing once the whole scope is disposed (S04-35 AC14).
    endOverview: () => ref.read(mapOverviewProvider.notifier).ender(),
    readBack: (id) async {
      if (disposed.isCompleted) return;
      await _lastPropertyIdReads(ref, id, disposed.future);
    },
    // The registry has no dependencies, so it outlives a rebuild of this
    // provider (D43, S05-20).
    tools: ref.watch(toolGuardsProvider),
  );
});

/// Makes the property [id] the current one through
/// [CurrentPropertySelector.select]: remembered across restarts, and the
/// Map tab's overview ends (S01-7 AC5, AC7, AC8; S04-14 AC1). False when
/// a map tool's "Keep editing" dropped the change (D43, S05-20 AC2).
Future<bool> selectCurrentProperty(WidgetRef ref, String id) =>
    ref.read(currentPropertySelectorProvider).select(id);
