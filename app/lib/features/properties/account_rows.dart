import 'package:material_ui/material_ui.dart';

import '../../core/catalog/county_directory.dart';
import '../../core/data/database.dart';
import '../../core/data/repositories/appraisal_account_repository.dart';
import '../../core/domain/property_input.dart';
import '../../core/widgets/advice_view.dart';
import 'county_names.dart';
import 'property_texts.dart';

/// One account row as the user edits it (S03-29 AC26): its number's text,
/// and its own county, kept apart from the dropdown so a county that isn't
/// the property's is never lost (O18).
final class AccountDraft {
  AccountDraft({this.id, String number = '', this.county})
    : number = TextEditingController(text: number);

  /// A row for the stored [account], keeping its id and county.
  factory AccountDraft.of(AppraisalAccount account) => AccountDraft(
    id: account.id,
    number: account.accountNumber,
    county: account.countyFips,
  );

  /// The stored account's id; null for a new row.
  final String? id;
  final TextEditingController number;

  /// The number field, checked again when another row or the counties
  /// change (repeats are per county).
  final numberKey = GlobalKey<FormFieldState<String>>();

  /// The row's own county; null until one is chosen or preset.
  String? county;

  /// Whether the user changed its number or county, so it is checked
  /// again as other rows change.
  var touched = false;

  void dispose() => number.dispose();
}

/// The property's counties and County, as the account rows read them.
typedef AccountCounties = ({String? countyFips, List<String> counties});

/// The county [draft] shows and is saved in ([accountRowCounty]).
String? effectiveCounty(AccountDraft draft, AccountCounties property) =>
    accountRowCounty(
      draft.county,
      countyFips: property.countyFips,
      counties: property.counties,
    );

/// [draft] as saved, or null for a blank row, which is dropped.
AccountFields? accountFieldsOf(AccountDraft draft, AccountCounties property) {
  final number = cleanAccountNumber(draft.number.text);
  if (number.isEmpty) return null;
  return AccountFields(
    id: draft.id,
    number: number,
    countyFips: effectiveCounty(draft, property),
  );
}

/// "Appraisal account numbers" on the property form (S01-7, S03-29 AC26):
/// a row per account with "Account number" and "Remove account number",
/// and under it a "County" dropdown when the property has two or more
/// counties or the row's county isn't one of them; then "Add account
/// number". A row whose county isn't one of the property's, or that has
/// none while the property has two or more, is highlighted with AC23's
/// advice; it never blocks Save (O18, Q110).
class AccountRows extends StatelessWidget {
  const AccountRows({
    super.key,
    required this.accounts,
    required this.property,
    required this.directory,
    required this.onAdd,
    required this.onRemove,
    required this.onCountyChanged,
    required this.onNumberChanged,
  });

  final List<AccountDraft> accounts;
  final AccountCounties property;
  final CountyDirectory? directory;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final void Function(int index, String county) onCountyChanged;

  /// A number changed, so other rows may now repeat it, or no longer do.
  final ValueChanged<int> onNumberChanged;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final draft in accounts)
        (
          number: draft.number.text,
          countyFips: effectiveCounty(draft, property),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            accountNumbersHeading,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        for (final (index, draft) in accounts.indexed)
          _AccountRow(
            key: ObjectKey(draft),
            draft: draft,
            county: rows[index].countyFips,
            earlier: rows.sublist(0, index),
            property: property,
            directory: directory,
            onRemove: () => onRemove(index),
            onCountyChanged: (county) => onCountyChanged(index, county),
            onNumberChanged: () => onNumberChanged(index),
          ),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: const Text(addAccountNumberLabel),
        ),
      ],
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    super.key,
    required this.draft,
    required this.county,
    required this.earlier,
    required this.property,
    required this.directory,
    required this.onRemove,
    required this.onCountyChanged,
    required this.onNumberChanged,
  });

  final AccountDraft draft;

  /// The county the row shows and is saved in.
  final String? county;

  /// The rows above, with their counties, for the repeat rule.
  final List<AccountRow> earlier;
  final AccountCounties property;
  final CountyDirectory? directory;
  final VoidCallback onRemove;
  final ValueChanged<String> onCountyChanged;
  final VoidCallback onNumberChanged;

  @override
  Widget build(BuildContext context) {
    final county = this.county;
    final counties = property.counties;
    final showsCounty = showsAccountCounty(county, counties: counties);
    final advice = accountCountyAdvice(
      county,
      counties: counties,
      countyName: county == null ? null : countyNameIn(directory, county),
      inForm: true,
    );
    final scheme = Theme.of(context).colorScheme;
    // The caution level's hue (S01-10's banner colours), as a border.
    final cautionColor = scheme.tertiary;
    final number = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            key: draft.numberKey,
            controller: draft.number,
            decoration: const InputDecoration(
              labelText: accountNumberLabel,
              border: OutlineInputBorder(),
              errorMaxLines: 3,
            ),
            onChanged: (_) => onNumberChanged(),
            validator: (text) => accountRowError(
              text ?? '',
              countyFips: county,
              earlier: earlier,
            ),
          ),
        ),
        IconButton(
          tooltip: removeAccountNumberTooltip,
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: onRemove,
        ),
      ],
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        number,
        if (showsCounty) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 48),
            child: _countyField(county, counties),
          ),
        ],
        if (advice != null)
          Padding(
            padding: const EdgeInsets.only(right: 48),
            child: AdviceView(
              advice,
              textKey: ValueKey('account-county-advice-${draft.number.text}'),
            ),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: advice == null
          ? content
          : Container(
              key: const ValueKey('account-row-highlight'),
              padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
              decoration: BoxDecoration(
                border: Border.all(color: cautionColor, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: content,
            ),
    );
  }

  Widget _countyField(String? county, List<String> counties) {
    final outside = county != null && !counties.contains(county);
    final items = [
      for (final fips in counties)
        DropdownMenuItem(
          value: fips,
          child: Text(countyDisplayName(directory, fips)),
        ),
      if (outside)
        DropdownMenuItem(
          value: county,
          child: Text(notOnPropertyLabel(countyDisplayName(directory, county))),
        ),
    ];
    return DropdownButtonFormField<String>(
      // A new key when the row's county or the choices change, so the field
      // shows them; the value is always one of the items.
      key: ValueKey('account-county-${counties.join(',')}-$county'),
      initialValue: county,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: accountCountyLabel,
        border: OutlineInputBorder(),
      ),
      items: items,
      onChanged: (fips) {
        if (fips != null) onCountyChanged(fips);
      },
    );
  }
}
