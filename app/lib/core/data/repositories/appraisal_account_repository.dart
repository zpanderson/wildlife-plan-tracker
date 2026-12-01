import 'package:drift/drift.dart';

import '../../domain/property_details_input.dart';
import '../../domain/property_input.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// "Enter an account number": a stored account always has one. The form
/// drops blank rows, so only a caller below the form sees it.
const accountNumberRequiredMessage = 'Enter an account number';

/// One appraisal account as the property form edits it (S03-29 AC24, O17):
/// its row's [id] (null for a new account), the number (cleaned with
/// `cleanAccountNumber`) and its county's FIPS code, or null.
final class AccountFields {
  const AccountFields({this.id, required this.number, this.countyFips});

  /// The fields of the stored [account], keeping its id.
  factory AccountFields.of(AppraisalAccount account) => AccountFields(
    id: account.id,
    number: account.accountNumber,
    countyFips: account.countyFips,
  );

  final String? id;
  final String number;
  final String? countyFips;

  /// The account as a row for [accountRowError].
  AccountRow get row => (number: number, countyFips: countyFips);

  /// Whether the number and county equal [account]'s.
  bool sameAs(AppraisalAccount account) =>
      number == account.accountNumber && countyFips == account.countyFips;

  /// The first rule about the account's own values that it breaks, as
  /// (field, message), or null (S03-29 AC24): S02-7's number rules
  /// (required here, 30 characters, the allowed characters), the repeat
  /// rule within its county against [others] (no county counting as one
  /// county, Q111), and a county code that isn't `48` and 3 digits. Whether
  /// the county is one of the property's is advice and isn't checked (O18).
  (String, String)? problem({List<AccountRow> others = const []}) {
    if (number.trim().isEmpty) return ('number', accountNumberRequiredMessage);
    final numberMessage = accountRowError(
      number,
      countyFips: countyFips,
      earlier: others,
    );
    if (numberMessage != null) return ('number', numberMessage);
    final county = countyFips;
    if (county != null && !isTexasCountyCode(county)) {
      return ('countyFips', 'Not a Texas county code: "$county"');
    }
    return null;
  }

  /// Throws an [ArgumentError] naming the first rule this account breaks
  /// ([problem]).
  void validate({List<AccountRow> others = const []}) {
    if (problem(others: others) case (final field, final message)) {
      throw ArgumentError.value(
        field == 'number' ? number : countyFips,
        field,
        message,
      );
    }
  }

  @override
  String toString() => 'AccountFields($id, $number, $countyFips)';
}

/// A property's appraisal accounts, rows of `appraisal_accounts` (S03-29
/// AC24; O17, O18, D5, D7, D14).
class AppraisalAccountRepository extends StampedRepository {
  AppraisalAccountRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  SimpleSelectStatement<$AppraisalAccountsTable, AppraisalAccount> _live(
    String propertyId,
  ) => db.select(db.appraisalAccounts)
    ..where((a) => a.propertyId.equals(propertyId) & a.deletedAt.isNull())
    ..orderBy([
      (a) => OrderingTerm.asc(a.position),
      (a) => OrderingTerm.asc(a.createdAt),
      (a) => OrderingTerm.asc(a.id),
    ]);

  /// Property [propertyId]'s live accounts, by position, then `created_at`,
  /// then id.
  Future<List<AppraisalAccount>> getForProperty(String propertyId) =>
      _live(propertyId).get();

  /// [getForProperty], emitted again whenever the accounts change.
  Stream<List<AppraisalAccount>> watchForProperty(String propertyId) =>
      _live(propertyId).watch();

  /// Makes property [propertyId]'s live accounts exactly [accounts], in
  /// that order (S03-29 AC24):
  /// - each new account, and each whose number or county differs from its
  ///   stored row, is checked first ([AccountFields.validate]), with the
  ///   repeat rule within its county against every other account; an
  ///   account equal to its stored row isn't checked again (S03-31 AC8's
  ///   rule);
  /// - the property's counties aren't read: an account in a county that
  ///   isn't the property's, or with no county, is stored as given (O18,
  ///   Q110);
  /// - an account is updated only when its number, county or position
  ///   differs; new accounts get UUID v4 ids; an id naming a deleted
  ///   account of this property brings it back (O18, Q110); live accounts
  ///   left out are soft-deleted with one `deleted_at` (D3); positions are
  ///   1 to n;
  /// - then `properties.account_numbers` is derived again
  ///   ([deriveAccountNumbers]), which neither stamps the property nor
  ///   records a change (D7).
  ///
  /// It runs inside the caller's transaction when there is one.
  ///
  /// Throws, writing nothing: an [ArgumentError] when an account breaks a
  /// rule, an id names no account or another property's account, or an id
  /// is listed twice; a [StateError] when there is no such property.
  Future<void> setAccounts(
    String propertyId,
    List<AccountFields> accounts,
  ) async {
    final s = await stamp();
    await db.transaction(() async {
      await _requireProperty(propertyId);
      final stored = await (db.select(
        db.appraisalAccounts,
      )..where((a) => a.propertyId.equals(propertyId))).get();
      final byId = {for (final row in stored) row.id: row};
      final ids = <String>{};
      for (final account in accounts) {
        final id = account.id;
        if (id == null) continue;
        if (!ids.add(id)) {
          throw ArgumentError.value(id, 'accounts', 'Account listed twice');
        }
        if (!byId.containsKey(id)) {
          final other = await (db.select(
            db.appraisalAccounts,
          )..where((a) => a.id.equals(id))).getSingleOrNull();
          throw ArgumentError.value(
            id,
            'accounts',
            other == null ? 'No such account' : "Not this property's account",
          );
        }
      }
      for (final (index, account) in accounts.indexed) {
        final row = account.id == null ? null : byId[account.id];
        if (row != null && account.sameAs(row)) continue;
        account.validate(
          others: [
            for (final (i, other) in accounts.indexed)
              if (i != index) other.row,
          ],
        );
      }
      for (final row in stored) {
        if (row.deletedAt == null && !ids.contains(row.id)) {
          await writer.softDelete(db.appraisalAccounts, row.id, s);
        }
      }
      for (final (index, account) in accounts.indexed) {
        final values = AppraisalAccountsCompanion(
          position: Value(index + 1),
          accountNumber: Value(account.number),
          countyFips: Value(account.countyFips),
        );
        final id = account.id;
        if (id == null) {
          await writer.insert(
            db.appraisalAccounts,
            values.copyWith(propertyId: Value(propertyId)),
            s,
          );
        } else {
          await writer.update(
            db.appraisalAccounts,
            id,
            values.copyWith(deletedAt: const Value(null)),
            s,
          );
        }
      }
      await deriveAccountNumbers(propertyId);
    });
  }

  /// Works out `properties.account_numbers` for property [propertyId]
  /// (S03-29 AC24; D7): its live accounts' numbers, in order. The one
  /// function that writes it, through `RowWriter.setDerived`, so the
  /// property isn't stamped and no change is recorded. Running it again
  /// changes nothing.
  Future<void> deriveAccountNumbers(String propertyId) async {
    final numbers = [
      for (final account in await getForProperty(propertyId))
        account.accountNumber,
    ];
    await writer.setDerived(
      db.properties,
      propertyId,
      PropertiesCompanion(accountNumbers: Value(numbers)),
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
