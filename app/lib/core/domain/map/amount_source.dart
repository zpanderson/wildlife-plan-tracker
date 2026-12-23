/// Whether an entry form's amount is what the map measured or a number the
/// person typed (S12-2; D90; docs/design/map-work.md 4.1 and 4.2). Pure: the
/// form gives the amount's text and takes the new one back.
library;

import '../formatting.dart';
import 'picked_places.dart';

/// The one rule of a form with places beside its amount.
///
/// The map proposes; a person's number is never lost or changed unasked:
///
/// - New work follows the places ticked until the person asks to type.
/// - An entry opens as it was saved, and opening it changes nothing.
/// - A number typed in this form stays when the places change. One the
///   entry was saved with gives way to the map's once the places change,
///   and is back with "Type a number instead".
final class AmountSource {
  /// For a form whose places give an amount ([measured]) and whose amount
  /// opens as [text]. [marked] is whether the entry was saved with its
  /// places' amount, and [hasPlaces] whether it names any.
  AmountSource({
    required this.measured,
    required bool isNew,
    String text = '',
    bool marked = false,
    bool hasPlaces = false,
  }) : _follows =
           measured &&
           (isNew || (_isEmpty(text) ? !hasPlaces : marked && hasPlaces));

  final bool measured;

  bool _follows;

  /// A number of the person's that the map's took the place of.
  var _kept = '';

  /// Whether the person typed, or asked to, since the form opened.
  var _typedHere = false;

  /// Whether the amount is the places', so its field doesn't show.
  bool get follows => _follows;

  /// Whether an entry saved with [text] is marked as its places' amount.
  bool isFromPlaces(String text) => _follows && !_isEmpty(text);

  /// Whether the amount is the places' once they change, with [text] in its
  /// field: not a number typed since the form opened.
  bool wouldFollow(String text) =>
      measured && (_follows || !_typedHere || _isEmpty(text));

  static bool _isEmpty(String text) => text.trim().isEmpty;

  /// The places ticked changed, or the map was read: the text for the
  /// amount, now that they give [now].
  String placesChanged(String text, PlacesAmount now) {
    if (!measured) return text;
    final amount = now.amount;
    if (_follows) {
      if (amount != null) return formatNumber(amount);
      // Nothing from the map: the person's number is back, or the last one
      // stands when a place can't be measured.
      if (_isEmpty(_kept) && now.unmeasured.isEmpty) return '';
      _follows = false;
      return _isEmpty(_kept) ? text : _kept;
    }
    if (amount == null || !wouldFollow(text)) return text;
    _kept = text;
    _follows = true;
    return formatNumber(amount);
  }

  /// The entry's date changed: the places gave [before] and now give [now],
  /// as they were on the new date. The same of both changes nothing, so a
  /// shape corrected since the entry was saved doesn't change its amount.
  String dateChanged(String text, PlacesAmount before, PlacesAmount now) =>
      _follows && now.amount != null && now.amount != before.amount
      ? formatNumber(now.amount!)
      : text;

  /// "Type a number instead": the person's number, or the map's to change.
  String typeInstead(String text) {
    _follows = false;
    _typedHere = true;
    return _isEmpty(_kept) ? text : _kept;
  }

  /// "Use the map: 12 boxes".
  String useTheMap(String text, double amount) {
    _kept = text;
    _follows = true;
    _typedHere = false;
    return formatNumber(amount);
  }

  /// The person typed in the amount's field, which also shows while no
  /// place is there to follow.
  void typed() {
    _typedHere = true;
    _follows = false;
  }
}
