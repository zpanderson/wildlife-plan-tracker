import 'package:drift/drift.dart';

import '../../domain/property_details_input.dart';
import '../../domain/property_input.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// One owner as the property form edits it (S03-29 AC4, O16): its row's
/// [id] (null for a new owner), the name, the mailing address and the
/// phone. The form passes cleaned values ([cleanAddress],
/// [cleanSingleLine]).
final class OwnerFields {
  const OwnerFields({
    this.id,
    required this.name,
    this.mailingStreet,
    this.mailingCity,
    this.mailingState,
    this.mailingZip,
    this.phone,
  });

  /// The fields of the stored [owner], keeping its id.
  factory OwnerFields.of(PropertyOwner owner) => OwnerFields(
    id: owner.id,
    name: owner.name,
    mailingStreet: owner.mailingStreet,
    mailingCity: owner.mailingCity,
    mailingState: owner.mailingState,
    mailingZip: owner.mailingZip,
    phone: owner.phone,
  );

  final String? id;
  final String name;
  final String? mailingStreet;
  final String? mailingCity;
  final String? mailingState;
  final String? mailingZip;
  final String? phone;

  /// The mailing address.
  Address get mailingAddress => Address(
    street: mailingStreet,
    city: mailingCity,
    state: mailingState,
    zip: mailingZip,
  );

  /// Whether every field equals [owner]'s.
  bool sameAs(PropertyOwner owner) =>
      name == owner.name &&
      mailingStreet == owner.mailingStreet &&
      mailingCity == owner.mailingCity &&
      mailingState == owner.mailingState &&
      mailingZip == owner.mailingZip &&
      phone == owner.phone;

  /// The first blocking rule this owner breaks (S03-29 AC1, section 1's
  /// owner card rows), as (field, message), or null: a name (required,
  /// since a stored owner always has one), S02-7's 100 characters and
  /// repeat rule against [others] (the other owners' names), then the
  /// lengths and formats of the mailing address and the phone.
  (String, String)? problem({List<String> others = const []}) {
    final String? nameMessage = name.trim().isEmpty
        ? ownerNameRequiredMessage
        : ownerError(name, earlier: others);
    for (final (field, message) in [
      ('name', nameMessage),
      (
        'mailingStreet',
        mailingStreet == null ? null : streetError(mailingStreet!),
      ),
      ('mailingCity', mailingCity == null ? null : cityError(mailingCity!)),
      ('mailingState', mailingState == null ? null : stateError(mailingState!)),
      ('mailingZip', mailingZip == null ? null : zipError(mailingZip!)),
      ('phone', phone == null ? null : phoneError(phone!)),
    ]) {
      if (message != null) return (field, message);
    }
    return null;
  }

  /// Throws an [ArgumentError] naming the first rule this owner breaks
  /// ([problem]).
  void validate({List<String> others = const []}) {
    if (problem(others: others) case (final field, final message)) {
      throw ArgumentError.value(name, field, message);
    }
  }

  @override
  String toString() => 'OwnerFields($id, $name)';
}

/// A property's owners, rows of `property_owners` (S03-29 AC4, AC6; O16,
/// D5, D7, D14).
class PropertyOwnerRepository extends StampedRepository {
  PropertyOwnerRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  SimpleSelectStatement<$PropertyOwnersTable, PropertyOwner> _live(
    String propertyId,
  ) => db.select(db.propertyOwners)
    ..where((o) => o.propertyId.equals(propertyId) & o.deletedAt.isNull())
    ..orderBy([
      (o) => OrderingTerm.asc(o.position),
      (o) => OrderingTerm.asc(o.createdAt),
      (o) => OrderingTerm.asc(o.id),
    ]);

  /// Property [propertyId]'s live owners, by position, then `created_at`,
  /// then id.
  Future<List<PropertyOwner>> getForProperty(String propertyId) =>
      _live(propertyId).get();

  /// [getForProperty], emitted again whenever the owners change.
  Stream<List<PropertyOwner>> watchForProperty(String propertyId) =>
      _live(propertyId).watch();

  /// Makes property [propertyId]'s live owners exactly [owners], in that
  /// order (S03-29 AC4):
  /// - each new or changed owner is checked first ([OwnerFields.validate]),
  ///   with the repeat rule against every other owner in [owners]; an owner
  ///   whose fields all equal its stored row isn't checked again (S03-31
  ///   AC8's rule), so a stored owner that breaks a rule never stops a save;
  /// - an owner is updated only when a field (or its position) differs;
  ///   new owners get UUID v4 ids; an id naming a deleted owner of this
  ///   property brings it back (O18, Q110); live owners left out are
  ///   soft-deleted with one `deleted_at` (D3); positions are 1 to n;
  /// - then `properties.owners` is derived again ([deriveOwners]), which
  ///   neither stamps the property nor records a change (D7).
  ///
  /// It runs inside the caller's transaction when there is one.
  ///
  /// Throws, writing nothing: an [ArgumentError] when an owner breaks a
  /// rule, an id names no owner or another property's owner, or an id is
  /// listed twice; a [StateError] when there is no such property.
  Future<void> setOwners(String propertyId, List<OwnerFields> owners) async {
    final s = await stamp();
    await db.transaction(() async {
      await _requireProperty(propertyId);
      final stored = await (db.select(
        db.propertyOwners,
      )..where((o) => o.propertyId.equals(propertyId))).get();
      final byId = {for (final row in stored) row.id: row};
      final ids = <String>{};
      for (final owner in owners) {
        final id = owner.id;
        if (id == null) continue;
        if (!ids.add(id)) {
          throw ArgumentError.value(id, 'owners', 'Owner listed twice');
        }
        if (!byId.containsKey(id)) {
          final other = await (db.select(
            db.propertyOwners,
          )..where((o) => o.id.equals(id))).getSingleOrNull();
          throw ArgumentError.value(
            id,
            'owners',
            other == null ? 'No such owner' : "Not this property's owner",
          );
        }
      }
      for (final (index, owner) in owners.indexed) {
        final row = owner.id == null ? null : byId[owner.id];
        if (row != null && owner.sameAs(row)) continue;
        owner.validate(
          others: [
            for (final (i, other) in owners.indexed)
              if (i != index) other.name,
          ],
        );
      }
      for (final row in stored) {
        if (row.deletedAt == null && !ids.contains(row.id)) {
          await writer.softDelete(db.propertyOwners, row.id, s);
        }
      }
      for (final (index, owner) in owners.indexed) {
        final values = PropertyOwnersCompanion(
          position: Value(index + 1),
          name: Value(owner.name),
          mailingStreet: Value(owner.mailingStreet),
          mailingCity: Value(owner.mailingCity),
          mailingState: Value(owner.mailingState),
          mailingZip: Value(owner.mailingZip),
          phone: Value(owner.phone),
        );
        final id = owner.id;
        if (id == null) {
          await writer.insert(
            db.propertyOwners,
            values.copyWith(propertyId: Value(propertyId)),
            s,
          );
        } else {
          await writer.update(
            db.propertyOwners,
            id,
            values.copyWith(deletedAt: const Value(null)),
            s,
          );
        }
      }
      await deriveOwners(propertyId);
    });
  }

  /// Works out `properties.owners` for property [propertyId] (S03-29 AC4,
  /// AC6; D7): its live owners' names, in order. The one function that
  /// writes it, through `RowWriter.setDerived`, so the property isn't
  /// stamped and no change is recorded. Running it again changes nothing.
  Future<void> deriveOwners(String propertyId) async {
    final names = [
      for (final owner in await getForProperty(propertyId)) owner.name,
    ];
    await writer.setDerived(
      db.properties,
      propertyId,
      PropertiesCompanion(owners: Value(names)),
    );
  }

  Future<void> _requireProperty(String propertyId) async {
    final property =
        await (db.select(db.properties)
              ..where((p) => p.id.equals(propertyId) & p.deletedAt.isNull()))
            .getSingleOrNull();
    if (property == null) throw StateError('No property $propertyId');
  }
}
