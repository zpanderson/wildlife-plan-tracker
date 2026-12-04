// S04-1 AC6: a fake of the phone's address lookup (D23), for S04-3's
// suggestions and the check screen. `TestApp` overrides
// `addressLookupProvider` with one that is unavailable, so no test reaches
// the plugin.
import 'dart:async';

import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/platform/address_lookup.dart';

/// One `find` the fake was asked.
typedef AddressLookupRequest = ({String query, GeoBounds? within});

/// An [AddressLookup] with canned results per query.
///
/// - [results] gives each query's answer; a query with none finds nothing
///   (an empty [AddressLookupFound]).
/// - [requests] records each query and its `within` box, in order.
/// - With [available] false, [isAvailable] is false and every `find` is
///   [AddressLookupUnavailable] (still recorded).
/// - With [holding] true, each `find` waits until the test releases it
///   ([release], [releaseAll]), for slow and out-of-order answers.
class FakeAddressLookup implements AddressLookup {
  FakeAddressLookup({this.available = true});

  bool available;

  /// Each query's answer.
  final results = <String, AddressLookupResult>{};

  /// The `find`s asked, in order.
  final requests = <AddressLookupRequest>[];

  /// How many times [isAvailable] was asked.
  var availabilityChecks = 0;

  /// Whether a `find` waits for [release] before it answers.
  bool holding = false;

  final _held = <({String query, Completer<void> release})>[];

  /// The queries waiting to be released, oldest first.
  List<String> get heldQueries => [for (final held in _held) held.query];

  /// The places [query] finds.
  void answer(String query, List<LookupPlace> places) =>
      results[query] = AddressLookupFound(places);

  /// [query] is unavailable (no signal, an error, a timeout).
  void fail(String query) => results[query] = const AddressLookupUnavailable();

  /// Lets the oldest waiting `find` for [query] answer. Throws a
  /// [StateError] when none waits.
  void release(String query) {
    final index = _held.indexWhere((held) => held.query == query);
    if (index < 0) throw StateError('No lookup for "$query" is waiting');
    _held.removeAt(index).release.complete();
  }

  /// Lets every waiting `find` answer, oldest first.
  void releaseAll() {
    final held = [..._held];
    _held.clear();
    for (final entry in held) {
      entry.release.complete();
    }
  }

  @override
  Future<bool> isAvailable() async {
    availabilityChecks++;
    return available;
  }

  @override
  Future<AddressLookupResult> find(String query, {GeoBounds? within}) async {
    requests.add((query: query, within: within));
    if (holding) {
      final release = Completer<void>();
      _held.add((query: query, release: release));
      await release.future;
    }
    if (!available) return const AddressLookupUnavailable();
    return results[query] ?? const AddressLookupFound([]);
  }
}
