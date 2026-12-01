import 'database.dart';
import 'repositories/appraisal_account_repository.dart';
import 'repositories/property_owner_repository.dart';
import 'repositories/property_repository.dart';

/// Saves a property with its owners and appraisal accounts (S03-29 AC5,
/// AC25; D10: a service owns a write across repositories).
class PropertyService {
  PropertyService({
    required this.db,
    required this.properties,
    required this.ownerRepository,
    required this.accountRepository,
  });

  final AppDatabase db;
  final PropertyRepository properties;
  final PropertyOwnerRepository ownerRepository;
  final AppraisalAccountRepository accountRepository;

  /// Creates a property from [fields] (no [propertyId]) or updates property
  /// [propertyId], then makes its owners [owners] and its accounts
  /// [accounts], in one transaction: the property first, since a new
  /// property's row must exist before its owners and accounts. Returns the
  /// property as stored afterwards, with its derived `owners` and
  /// `account_numbers`.
  ///
  /// When any part fails its checks ([PropertyRepository.create] or
  /// `update`, [PropertyOwnerRepository.setOwners],
  /// [AppraisalAccountRepository.setAccounts]), it throws their error and
  /// nothing is written, the property included. Whether an account's
  /// county is one of the property's is never checked (O18).
  Future<Property> save({
    String? propertyId,
    required PropertyFields fields,
    List<OwnerFields> owners = const [],
    List<AccountFields> accounts = const [],
  }) => db.transaction(() async {
    final property = propertyId == null
        ? await properties.create(fields)
        : await properties.update(propertyId, fields);
    await ownerRepository.setOwners(property.id, owners);
    await accountRepository.setAccounts(property.id, accounts);
    return (await properties.getById(property.id))!;
  });
}
