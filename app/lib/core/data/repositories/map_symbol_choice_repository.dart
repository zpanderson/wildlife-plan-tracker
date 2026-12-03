import 'package:drift/drift.dart';

import '../../domain/ids.dart';
import '../../domain/map/map_symbol.dart';
import '../../domain/map/symbol_library.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// A property's own map icons (S04-9; O31, D26, D27; design 4.6): one row
/// of `map_symbol_choices` per property and symbol, written through
/// `RowWriter` (D5).
///
/// Reading is tolerant and writing is strict (D16): [watchChoices] keeps
/// ids and symbol names this build doesn't have as stored, and
/// [setPicture] only writes a picture of this build's library.
class MapSymbolChoiceRepository extends StampedRepository {
  MapSymbolChoiceRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Sets the picture [symbol] shows on property [propertyId] to
  /// [pictureId]; null is "Reset to default" (S04-9 AC1).
  ///
  /// - The first choice inserts the row with the id [mapSymbolChoiceId]
  ///   gives (D1, D27); later ones change only `picture`.
  /// - The symbol's default id is stored as null, the same write as a
  ///   reset, so the default itself is never stored.
  /// - A reset sets `picture` to null and keeps the row live; a reset with
  ///   no row writes nothing. The value already stored writes nothing.
  ///
  /// Throws an [ArgumentError] for an id the library doesn't have (a blank
  /// one included), and a [StateError] when there is no such property or
  /// it is deleted, as `PropertyRepository` does (AC2). Nothing is written
  /// then.
  Future<void> setPicture(
    String propertyId,
    MapSymbol symbol,
    String? pictureId,
  ) async {
    if (pictureId != null) {
      if (pictureId.trim().isEmpty) {
        throw ArgumentError.value(pictureId, 'pictureId', 'is blank');
      }
      if (!symbolPictures.containsKey(pictureId)) {
        throw ArgumentError.value(
          pictureId,
          'pictureId',
          "isn't a picture of the library",
        );
      }
    }
    final picture = pictureId == defaultPictureOf(symbol).id ? null : pictureId;
    final id = mapSymbolChoiceId(propertyId, symbol.name);
    final s = await stamp();
    await db.transaction(() async {
      final property =
          await (db.select(db.properties)
                ..where((p) => p.id.equals(propertyId) & p.deletedAt.isNull()))
              .getSingleOrNull();
      if (property == null) throw StateError('No property $propertyId');
      final row = await (db.select(
        db.mapSymbolChoices,
      )..where((c) => c.id.equals(id))).getSingleOrNull();
      if (row == null) {
        if (picture == null) return;
        await writer.insert(
          db.mapSymbolChoices,
          MapSymbolChoicesCompanion(
            id: Value(id),
            propertyId: Value(propertyId),
            symbol: Value(symbol.name),
            picture: Value(picture),
          ),
          s,
        );
        return;
      }
      if (row.deletedAt != null) {
        // A deleted row is no choice; only a picture brings it back (D3).
        if (picture == null) return;
        await writer.update(
          db.mapSymbolChoices,
          id,
          MapSymbolChoicesCompanion(
            picture: Value(picture),
            deletedAt: const Value(null),
          ),
          s,
        );
        return;
      }
      await writer.update(
        db.mapSymbolChoices,
        id,
        MapSymbolChoicesCompanion(picture: Value(picture)),
        s,
      );
    });
  }

  /// Property [propertyId]'s choices, emitted again whenever they change
  /// (S04-9 AC3). Each live row's picture by its symbol name, as stored:
  /// ids and names this build doesn't have are kept (D16, D17). A null
  /// picture or a deleted row is no choice. With two live rows for one
  /// symbol, the one changed last counts, then the higher id. Another
  /// property's rows never appear.
  Stream<SymbolChoices> watchChoices(String propertyId) =>
      _choices(propertyId).watch().map(_fold).distinct();

  /// [watchChoices]' value, read once.
  Future<SymbolChoices> getChoices(String propertyId) async =>
      _fold(await _choices(propertyId).get());

  SimpleSelectStatement<$MapSymbolChoicesTable, MapSymbolChoice> _choices(
    String propertyId,
  ) => db.select(db.mapSymbolChoices)
    ..where((c) => c.propertyId.equals(propertyId) & c.deletedAt.isNull())
    ..orderBy([
      (c) => OrderingTerm.asc(c.updatedAt),
      (c) => OrderingTerm.asc(c.id),
    ]);

  /// The rows, oldest change first, to choices: a later row of a symbol
  /// replaces an earlier one.
  static SymbolChoices _fold(List<MapSymbolChoice> rows) {
    final latest = <String, String?>{};
    for (final row in rows) {
      latest[row.symbol] = row.picture;
    }
    latest.removeWhere((_, picture) => picture == null);
    return SymbolChoices(latest);
  }
}
