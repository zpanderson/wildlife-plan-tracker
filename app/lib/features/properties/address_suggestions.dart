// Address suggestions in the property form (S04-3, O24, O25, D23; map and
// address design 4.1): the pause, one request at a time per address, the
// notice under the address, and the list under the part of the address the
// user typed in, scrolled into view (D04-5). Used by the physical address
// and each owner card. What to ask and how an answer becomes suggestions
// are the domain's rules (`core/domain/address_lookup.dart`); this file
// only decides when.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

import '../../core/domain/address_lookup.dart';
import '../../core/domain/map/geometry.dart' show GeoBounds;
import '../../core/domain/property_details_input.dart';
import '../../core/platform/address_lookup.dart';
import 'property_texts.dart';

/// The part of an address a field belongs to: the list shows under the part
/// the user last edited (D04-5). State and ZIP share a row, so one part.
enum AddressPart { street, city, stateZip }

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

  /// The part the user last edited, and the part the list showing is under.
  var _editedPart = AddressPart.stateZip;
  var _shownPart = AddressPart.stateZip;
  var _listsShown = 0;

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

  /// The part of the address the list showing is under: the one the user
  /// last edited when its answer came (D04-5). It stays there while the
  /// user types on, until another answer replaces it.
  AddressPart get shownPart => _shownPart;

  /// The part of the address the user last edited.
  AddressPart get editedPart => _editedPart;

  /// How many times an answer's list has appeared or replaced another, so a
  /// view knows when to bring it into view (D04-5 criterion 4).
  int get listsShown => _listsShown;

  /// The suggestion picked in this edit, if any, for `addressPointOnSave`.
  /// Kept after a hand edit: the rule decides what it means (S04-2).
  PickedAddress? get picked => switch (_picked) {
    final suggestion? => (address: suggestion.address, point: suggestion.point),
    null => null,
  };

  /// The user changed the street, city, state or ZIP ([part]; with none,
  /// the part last edited): the pause starts again.
  void userEdited([AddressPart? part]) {
    if (_closed || _lookup == null) return;
    if (part != null) _editedPart = part;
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
    if (suggestions.isNotEmpty) {
      _shownPart = _editedPart;
      _listsShown++;
    }
    notifyListeners();
  }
}

/// The notice under an address while the lookup is available (S04-3 AC7):
/// under the State and ZIP row, wherever the list shows (D04-5).
class AddressLookupNotice extends StatelessWidget {
  const AddressLookupNotice({super.key, required this.suggester});

  final AddressSuggester suggester;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: suggester,
      builder: (context, _) {
        if (suggester.lookup == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            addressLookupNotice,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }
}

/// A part of an address ([field]: Street, City, or the State and ZIP row)
/// with the suggestions under it while they are for this [part] (S04-3
/// AC4, D04-5): headed "Suggested addresses, from Google", with "Hide
/// suggestions", and a row per suggestion.
///
/// When an answer's list appears here or replaces another, the form
/// scrolls as little as it takes to show [field] down to the first row;
/// when that is taller than the room, [field]'s top goes to the room's
/// top. When the list goes here for another reason than a pick or "Hide
/// suggestions" in it (the pause ended on another query, or an answer
/// brought none) while the user is editing a part below this one, the
/// content below stays where it was on screen, so the field typed in
/// doesn't move (D04-7). Focus and the caret are left alone.
class AddressSuggestionsSlot extends StatefulWidget {
  const AddressSuggestionsSlot({
    super.key,
    required this.suggester,
    required this.part,
    required this.field,
    this.spacing = 16,
    this.onPicked,
  });

  final AddressSuggester suggester;
  final AddressPart part;
  final Widget field;

  /// The space under the list, as under the form's fields.
  final double spacing;

  /// After a pick has filled the fields.
  final VoidCallback? onPicked;

  @override
  State<AddressSuggestionsSlot> createState() => _AddressSuggestionsSlotState();
}

class _AddressSuggestionsSlotState extends State<AddressSuggestionsSlot> {
  final _firstRow = GlobalKey();

  /// The list with the space under it: the height the slot loses when it
  /// goes.
  final _listBox = GlobalKey();

  /// Whether the list showed here when last seen, and whether a pick or a
  /// hide in this list is closing it now.
  var _wasShowing = false;
  var _closingHere = false;

  /// The suggester's [AddressSuggester.listsShown] last seen here: a list
  /// that arrives after it is a new one.
  late int _seen;

  @override
  void initState() {
    super.initState();
    _seen = widget.suggester.listsShown;
    _wasShowing = _showing;
    widget.suggester.addListener(_changed);
  }

  @override
  void didUpdateWidget(AddressSuggestionsSlot old) {
    super.didUpdateWidget(old);
    if (!identical(old.suggester, widget.suggester)) {
      old.suggester.removeListener(_changed);
      widget.suggester.addListener(_changed);
      _seen = widget.suggester.listsShown;
      _wasShowing = _showing;
    }
  }

  @override
  void dispose() {
    widget.suggester.removeListener(_changed);
    super.dispose();
  }

  bool get _showing {
    final suggester = widget.suggester;
    return suggester.lookup != null &&
        suggester.suggestions.isNotEmpty &&
        suggester.shownPart == widget.part;
  }

  void _changed() {
    final suggester = widget.suggester;
    final arrived = suggester.listsShown != _seen;
    _seen = suggester.listsShown;
    final showing = _showing;
    if (_wasShowing &&
        !showing &&
        !_closingHere &&
        suggester.editedPart.index > widget.part.index) {
      _keepBelowStill();
    }
    _wasShowing = showing;
    setState(() {});
    if (arrived && _showing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  /// The list is going while the user edits a part below it: moves the
  /// scroll offset back by the list's height before the next layout, so
  /// the content below it (the field typed in) stays where it is on screen
  /// (D04-7).
  void _keepBelowStill() {
    final list = _listBox.currentContext?.findRenderObject();
    final position = Scrollable.maybeOf(context)?.position;
    if (list is! RenderBox || !list.hasSize || position == null) return;
    final target = math.max(
      position.minScrollExtent,
      position.pixels - list.size.height,
    );
    if (target != position.pixels) position.jumpTo(target);
  }

  /// Brings the rect from the field's top to the first row's bottom into
  /// view with the least movement; when it is taller than the room, puts
  /// the field's top at the room's top (D04-5 criteria 1 to 5).
  void _reveal() {
    if (!mounted || !_showing) return;
    final slot = context.findRenderObject();
    final row = _firstRow.currentContext?.findRenderObject();
    if (slot is! RenderBox || row is! RenderBox) return;
    if (!slot.attached || !row.attached) return;
    final viewport = RenderAbstractViewport.maybeOf(slot);
    final position = Scrollable.maybeOf(context)?.position;
    if (viewport == null || position == null) return;
    final rowBottom = row
        .localToGlobal(Offset(0, row.size.height), ancestor: slot)
        .dy;
    final rect = Offset.zero & Size(slot.size.width, rowBottom);
    // The offsets that put the rect's top at the room's top, and its
    // bottom at the room's bottom.
    final atTop = viewport.getOffsetToReveal(slot, 0, rect: rect).offset;
    final atEnd = viewport.getOffsetToReveal(slot, 1, rect: rect).offset;
    final current = position.pixels;
    final wanted = atEnd <= atTop ? current.clamp(atEnd, atTop) : atTop;
    final target = wanted.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - current).abs() < 0.5) return;
    position.animateTo(
      target,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final suggester = widget.suggester;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        widget.field,
        if (_showing)
          Padding(
            key: _listBox,
            padding: EdgeInsets.only(bottom: widget.spacing),
            child: Card.outlined(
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
                          onPressed: () {
                            _closingHere = true;
                            suggester.hide();
                            _closingHere = false;
                          },
                        ),
                      ],
                    ),
                  ),
                  for (final (index, suggestion)
                      in suggester.suggestions.indexed)
                    ListTile(
                      key: index == 0 ? _firstRow : null,
                      minTileHeight: 48,
                      leading: const Icon(Icons.place_outlined),
                      title: Text(suggestion.address.oneLine ?? ''),
                      onTap: () {
                        _closingHere = true;
                        suggester.pick(suggestion);
                        _closingHere = false;
                        widget.onPicked?.call();
                      },
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
