// Address suggestions in the property form (S04-3, O24, O25, D23; map and
// address design 4.1): the pause, one request at a time per address, and
// the list under the address. Used by the physical address and each owner
// card. What to ask and how an answer becomes suggestions are the domain's
// rules (`core/domain/address_lookup.dart`); this file only decides when.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/domain/address_lookup.dart';
import '../../core/domain/map/geometry.dart' show GeoBounds;
import '../../core/domain/property_details_input.dart';
import '../../core/platform/address_lookup.dart';
import 'property_texts.dart';

/// The suggestions for one address in a form: its four fields, and the
/// lookup when this phone has one.
///
/// - Only the user's own edits ([userEdited]) start the pause: opening the
///   form or filling the fields from a pick asks nothing (D23).
/// - [lookupPause] after the last edit, [lookupQuery]'s query is asked,
///   unless it is the last one asked or the address a pick just filled in.
/// - One request at a time: a query due while one runs waits for it, and
///   an answer is shown only while its query is still the current one.
/// - An unavailable, empty or failed lookup shows nothing (NFR-15).
/// - After [close] (the form is saving or closing) nothing is asked and
///   every answer is ignored.
class AddressSuggester extends ChangeNotifier {
  AddressSuggester({
    required this.street,
    required this.city,
    required this.state,
    required this.zip,
    required this.keepPoints,
    this.within,
  });

  final TextEditingController street;
  final TextEditingController city;
  final TextEditingController state;
  final TextEditingController zip;

  /// Whether a suggestion may carry a point: the property's physical
  /// address, not an owner's mailing address (design 4.2).
  final bool keepPoints;

  /// The lookup's search box: [texasLookupBounds] for the physical address,
  /// none for an owner's.
  final GeoBounds? within;

  AddressLookup? _lookup;
  Timer? _pause;

  /// The last query asked, or the query of the address a pick filled in.
  String? _lastAsked;

  /// Whether a request is running now.
  var _asking = false;

  /// Bumped by a pick, a hide and [close], so an answer asked before one
  /// of them is never shown.
  var _round = 0;
  var _closed = false;
  var _suggestions = const <AddressSuggestion>[];

  /// The query [suggestions] answer, or null with none showing.
  String? _shownFor;
  AddressSuggestion? _picked;

  /// The phone's lookup, or null while it isn't available: then nothing is
  /// asked and no notice shows.
  AddressLookup? get lookup => _lookup;
  set lookup(AddressLookup? value) {
    if (_closed || identical(value, _lookup)) return;
    _lookup = value;
    notifyListeners();
  }

  /// The suggestions showing, at most [maxSuggestions].
  List<AddressSuggestion> get suggestions => _suggestions;

  /// The suggestion picked in this edit, if any, for `addressPointOnSave`.
  /// Kept after a hand edit: the rule decides what it means (S04-2).
  PickedAddress? get picked => switch (_picked) {
    final suggestion? => (address: suggestion.address, point: suggestion.point),
    null => null,
  };

  /// The user changed the street, city, state or ZIP: the pause starts
  /// again.
  void userEdited() {
    if (_closed || _lookup == null) return;
    _pause?.cancel();
    _pause = Timer(lookupPause, _paused);
  }

  /// Fills the four fields with [suggestion]'s parts and closes the list.
  /// The filled address isn't asked again.
  void pick(AddressSuggestion suggestion) {
    if (_closed) return;
    final address = suggestion.address;
    street.text = address.street ?? '';
    city.text = address.city ?? '';
    state.text = address.state ?? '';
    zip.text = address.zip ?? '';
    _picked = suggestion;
    _pause?.cancel();
    _pause = null;
    _lastAsked = _currentQuery;
    _round++;
    _show(const [], null);
  }

  /// Closes the list with nothing filled.
  void hide() {
    if (_closed) return;
    _round++;
    _show(const [], null);
  }

  /// Stops for good: the form is saving or closing. Save never waits on a
  /// lookup (NFR-15).
  void close() {
    _closed = true;
    _pause?.cancel();
    _pause = null;
    _round++;
  }

  @override
  void dispose() {
    close();
    super.dispose();
  }

  String? get _currentQuery => lookupQuery(
    street: street.text,
    city: city.text,
    state: state.text,
    zip: zip.text,
  );

  void _paused() {
    _pause = null;
    if (_closed) return;
    // Suggestions for another address than the one typed now go.
    if (_shownFor != null && _shownFor != _currentQuery) {
      _show(const [], null);
    }
    _askIfDue();
  }

  void _askIfDue() {
    final lookup = _lookup;
    if (_closed || lookup == null || _asking) return;
    final query = _currentQuery;
    if (query == null || query == _lastAsked) return;
    _lastAsked = query;
    _asking = true;
    unawaited(_ask(lookup, query, _round));
  }

  Future<void> _ask(AddressLookup lookup, String query, int round) async {
    AddressLookupResult result;
    try {
      result = await lookup.find(query, within: within);
    } on Object {
      result = const AddressLookupUnavailable();
    }
    if (_closed) return;
    _asking = false;
    if (result is AddressLookupFound &&
        round == _round &&
        query == _currentQuery) {
      _show(
        suggestionsFrom(
          result.places,
          typed: Address(
            street: street.text,
            city: city.text,
            state: state.text,
            zip: zip.text,
          ),
          keepPoints: keepPoints,
        ),
        query,
      );
    }
    // The user may have typed on and paused while it ran (AC3); a pause
    // still running asks when it ends.
    if (_pause == null) _askIfDue();
  }

  void _show(List<AddressSuggestion> suggestions, String? query) {
    if (_suggestions.isEmpty && suggestions.isEmpty) {
      _shownFor = null;
      return;
    }
    _suggestions = suggestions;
    _shownFor = suggestions.isEmpty ? null : query;
    notifyListeners();
  }
}

/// Under an address: the notice while the lookup is available (AC7), then
/// the suggestions, if any, headed "Suggested addresses, from Google",
/// with "Hide suggestions" (AC4). Shows nothing while the lookup isn't
/// available.
class AddressSuggestionsView extends StatelessWidget {
  const AddressSuggestionsView({
    super.key,
    required this.suggester,
    this.onPicked,
  });

  final AddressSuggester suggester;

  /// After a pick has filled the fields.
  final VoidCallback? onPicked;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: suggester,
      builder: (context, _) {
        if (suggester.lookup == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final suggestions = suggester.suggestions;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                addressLookupNotice,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Card.outlined(
                  key: const ValueKey('address-suggestions'),
                  margin: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  suggestionsHeading,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: hideSuggestionsTooltip,
                              icon: const Icon(Icons.close),
                              onPressed: suggester.hide,
                            ),
                          ],
                        ),
                      ),
                      for (final suggestion in suggestions)
                        ListTile(
                          minTileHeight: 48,
                          leading: const Icon(Icons.place_outlined),
                          title: Text(suggestion.address.oneLine ?? ''),
                          onTap: () {
                            suggester.pick(suggestion);
                            onPicked?.call();
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
