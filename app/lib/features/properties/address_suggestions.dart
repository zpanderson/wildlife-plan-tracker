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
/// - An "unavailable" answer isn't remembered for its query: the user's
///   next pause on the same text, or returning to an address field
///   ([userReturned]), asks it once more. Never a timer or the network
///   coming back (S04-27 AC2, overview design 5.5).
/// - One request at a time: a query due while one runs waits for it, and
///   an answer is shown only while its query is still the current one.
/// - An unavailable, empty or failed lookup shows nothing (NFR-15).
/// - After [close] (the form is saving or closing) nothing is asked and
///   every answer is ignored, until [reopen] (S05-24: a refused Save
///   leaves the form open).
/// - While [held] (an owner card whose address follows the property's,
///   S04-44) nothing is asked, no list shows and an answer that comes is
///   ignored; once released, the user's next edit asks as before.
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

  /// Whether [_lastAsked]'s answer was "unavailable" (S04-27 AC2): then it
  /// isn't remembered as that query's answer, and the user's next action
  /// on the address (a pause after typing, or returning to a field) asks
  /// it once more.
  var _lastUnavailable = false;

  /// Whether a pause after the user's own action ended while a request
  /// ran, so the query due when it returns has a user action behind it
  /// (S04-27 AC2; overview design 5.5).
  var _userDue = false;

  /// Whether a request is running now.
  var _asking = false;

  /// Bumped by a pick, a hide and [close], so an answer asked before one
  /// of them is never shown.
  var _round = 0;
  var _closed = false;
  var _held = false;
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

  /// Whether the address follows another one and asks nothing (S04-44
  /// AC2): an owner card with "Mailing address is the property's address"
  /// checked. Holding it stops the pause, hides the list and drops any
  /// answer on its way; releasing it asks nothing by itself.
  bool get held => _held;
  set held(bool value) {
    if (_closed || value == _held) return;
    _held = value;
    if (!value) return;
    _pause?.cancel();
    _pause = null;
    _userDue = false;
    _round++;
    _show(const [], null);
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
    if (_closed || _held || _lookup == null) return;
    if (part != null) _editedPart = part;
    _pause?.cancel();
    _pause = Timer(lookupPause, _paused);
  }

  /// The user returned to [part]'s field (it gained focus) without
  /// changing it (S04-27 AC2). When the address's last answer was
  /// "unavailable", its query is asked once more after [lookupPause], and
  /// a list it brings shows under [part]. Otherwise nothing happens: a
  /// query that got suggestions, or no match, isn't asked again.
  void userReturned(AddressPart part) {
    if (_closed || _held || _lookup == null) return;
    if (!_lastUnavailable || _currentQuery != _lastAsked) return;
    _editedPart = part;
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
    _lastUnavailable = false;
    _userDue = false;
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
    // A request running now is answered to no one: once reopened, its
    // query is asked again rather than taken as answered.
    if (_asking) _lastAsked = null;
  }

  /// Asks again after [close]: the form that closed it is open after all
  /// (added for D04-19; since S05-19 no navigation keeps a discarded form,
  /// and a refused Save reopens it, S05-24). Nothing is asked by this
  /// alone; the user's next edit asks as before. A list showing when it
  /// closed still shows. A request that ran when it closed is answered to
  /// no one: its query is asked once more when it returns after the
  /// reopen, or on the user's next pause if it returned while closed
  /// (observation 139: once, never in a loop).
  void reopen() {
    _closed = false;
    _userDue = false;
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

  /// The pause after the user's own action ended: typing ([userEdited]) or
  /// returning to a field ([userReturned]).
  void _paused() {
    _pause = null;
    if (_closed) return;
    // Suggestions for another address than the one typed now go.
    if (_shownFor != null && _shownFor != _currentQuery) {
      _show(const [], null);
    }
    _userDue = true;
    _askIfDue();
  }

  /// Asks the current query unless a request runs (it asks when that one
  /// returns), the query is null, or it was the last one asked. The last
  /// one is asked again only when its answer was "unavailable" and a user
  /// action is behind this ask ([_userDue]), never by a timer or by an
  /// answer arriving, so it can't loop (S04-27 AC2, overview design 5.5).
  void _askIfDue() {
    final lookup = _lookup;
    if (_closed || _held || lookup == null || _asking) return;
    final userDue = _userDue;
    _userDue = false;
    final query = _currentQuery;
    if (query == null) return;
    if (query == _lastAsked && !(_lastUnavailable && userDue)) return;
    _lastAsked = query;
    _lastUnavailable = false;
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
    // Cleared even when closed, so a [reopen] can ask.
    _asking = false;
    if (_closed) return;
    // "Unavailable" isn't this query's answer: the user's next action on
    // the address asks it again (S04-27 AC2). A pick since then has made
    // its own address the last one asked; that stays.
    if (result is AddressLookupUnavailable && _lastAsked == query) {
      _lastUnavailable = true;
    }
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
/// top. When the list goes here, for any reason (the pause ended on
/// another query, an answer brought none, a pick or "Hide suggestions"),
/// while the user is editing a part below this one, the content below
/// stays where it was on screen, so the field typed in doesn't move (D04-7,
/// D04-8), unless the focused field lies above the list: then nothing is
/// corrected and the focused field stays put (S04-27 AC4). Focus and the
/// caret are left alone. Focus coming into [field] tells the suggester the
/// user returned to the address (S04-27 AC2).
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

  /// Whether the list showed here when last seen.
  var _wasShowing = false;

  /// The suggester's [AddressSuggester.listsShown] last seen here: a list
  /// that arrives after it is a new one.
  late int _seen;

  /// Whether the focused field was in this part when focus last changed.
  var _hadFocus = false;

  @override
  void initState() {
    super.initState();
    _seen = widget.suggester.listsShown;
    _wasShowing = _showing;
    widget.suggester.addListener(_changed);
    FocusManager.instance.addListener(_focusChanged);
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
    FocusManager.instance.removeListener(_focusChanged);
    widget.suggester.removeListener(_changed);
    super.dispose();
  }

  /// Focus moved: when it came into this part's field from outside it, the
  /// user returned to the address (S04-27 AC2). Moving between State and
  /// ZIP stays in one part.
  void _focusChanged() {
    if (!mounted) return;
    final focused = FocusManager.instance.primaryFocus?.context;
    final has =
        focused != null &&
        focused.mounted &&
        identical(
          focused.findAncestorStateOfType<_AddressSuggestionsSlotState>(),
          this,
        );
    if (has && !_hadFocus) widget.suggester.userReturned(widget.part);
    _hadFocus = has;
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
        suggester.editedPart.index > widget.part.index &&
        !_focusedFieldAbove()) {
      _keepBelowStill();
    }
    _wasShowing = showing;
    setState(() {});
    if (arrived && _showing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  /// Whether a text field in this form has focus and lies above the list,
  /// such as Street address tapped after typing in City (S04-27 AC4, QA's
  /// R8d.1). Then the list going moves nothing above it, so the focused
  /// field stays where it is with no correction. With no field focused, or
  /// one in another scroll view, the correction keys on the part last
  /// edited, as before (D04-7, D04-8).
  bool _focusedFieldAbove() {
    final focused = FocusManager.instance.primaryFocus?.context;
    final list = _listBox.currentContext?.findRenderObject();
    final position = Scrollable.maybeOf(context)?.position;
    if (focused == null || !focused.mounted) return false;
    if (list is! RenderBox || !list.hasSize || !list.attached) return false;
    if (focused.findAncestorStateOfType<EditableTextState>() == null) {
      return false;
    }
    if (!identical(Scrollable.maybeOf(focused)?.position, position)) {
      return false;
    }
    final box = focused.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return false;
    final fieldTop = box.localToGlobal(Offset.zero).dy;
    final listTop = list.localToGlobal(Offset.zero).dy;
    return fieldTop < listTop;
  }

  /// The list is going while the user edits a part below it: moves the
  /// scroll offset back by the list's height before the next layout, so
  /// the content below it (the field typed in) stays where it is on screen
  /// (D04-7, D04-8).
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
                          onPressed: suggester.hide,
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
                        suggester.pick(suggestion);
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
