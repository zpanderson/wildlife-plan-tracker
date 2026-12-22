import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/year_providers.dart';
import '../../core/catalog/county_directory.dart';
import '../../core/catalog/county_directory_provider.dart';
import '../../core/catalog/property_location.dart' show districtSourceLine;
import '../../core/data/database.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/annual_report.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/month_day.dart';
import '../../core/domain/property_details_input.dart';
import '../../core/domain/property_input.dart';
import '../../core/domain/report/report_labels.dart';
import '../../core/domain/report_requirement.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/open_link.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/system_bar.dart';
import 'county_names.dart';
import 'map_icons_row.dart';
import 'map_point_row.dart';
import 'photo_storage_section.dart';
import 'property_documents_section.dart';
import 'property_texts.dart';
import 'species_row.dart';

/// "Property details" at `/properties/<id>` (S03-1 AC4 to AC6; S03-29
/// AC13, AC14, AC27): the property's fields, its appraisal accounts, its
/// appraisal district, its annual report and its owners, with "Edit", and
/// its map point (AC19 to AC21); then
/// the photos on this phone (S03-15 AC11) and the phone's saved map
/// imagery (S03-8 AC13).
class PropertyDetailsScreen extends ConsumerWidget {
  const PropertyDetailsScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final property = ref.watch(propertyProvider(propertyId));
    final owners = ref.watch(propertyOwnersProvider(propertyId));
    final accounts = ref.watch(appraisalAccountsProvider(propertyId));
    final error = property.error ?? owners.error ?? accounts.error;
    final found = property.value;
    if (property.hasValue && found == null) {
      return const _Message(propertyMissingMessage);
    }
    return switch ((found, owners.value, accounts.value)) {
      (final Property p, final ownerRows?, final accountRows?) => _Details(
        property: p,
        owners: ownerRows,
        accounts: accountRows,
      ),
      _ when error != null => const _Message(propertyLoadFailedMessage),
      _ => Scaffold(
        appBar: AppBar(title: const Text(propertyDetailsLabel)),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(propertyDetailsLabel)),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
      ),
    ),
  );
}

class _Details extends ConsumerWidget {
  const _Details({
    required this.property,
    required this.owners,
    required this.accounts,
  });

  final Property property;
  final List<PropertyOwner> owners;
  final List<AppraisalAccount> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final directoryValue = ref.watch(countyDirectoryProvider);
    final directory = directoryValue.value;
    final directoryFailed = directoryValue.hasError && !directoryValue.hasValue;
    final additional = shownAdditionalCounties(
      readAdditionalCounties(property.additionalCounties),
      property.countyFips,
    );
    final counties = accountCounties(
      countyFips: property.countyFips,
      additionalCounties: additional,
    );
    final address = Address(
      street: property.addressStreet,
      city: property.addressCity,
      state: property.addressState,
      zip: property.addressZip,
    );
    final fenceAdvice = highFenceAdvice(
      property.highFence,
      property.highFenceNote,
    );
    final totalAcres = property.totalAcres;
    final wildlifeAcres = property.wildlifeAcres;
    return Scaffold(
      appBar: AppBar(
        title: Text(property.name),
        actions: [
          TextButton(
            onPressed: () => context.push(AppRoutes.editProperty(property.id)),
            child: const Text(editLabel),
          ),
        ],
      ),
      // One column of cards, built whole; it scrolls on a small screen
      // (S03-29 AC15). S09-1 (R1): Land, Appraisal district, Owners,
      // Report, Documents and Map, each hiding its unset rows behind one
      // "Add …" link that opens Edit.
      body: SingleChildScrollView(
        padding: padAboveSystemBar(
          context,
          const EdgeInsets.fromLTRB(16, 8, 16, 32),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DetailsCard(
              key: const ValueKey('details-card-land'),
              title: landHeading,
              propertyId: property.id,
              rows: [
                (countyLabelText, property.county, null, null),
                (
                  additionalCountiesLabel,
                  additional.isEmpty
                      ? null
                      : additional
                            .map((fips) => countyDisplayName(directory, fips))
                            .join(', '),
                  directoryFailed && additional.isNotEmpty
                      ? countyListFailedMessage
                      : null,
                  null,
                ),
                (
                  totalAcresLabel,
                  totalAcres == null ? null : acresLabel(totalAcres),
                  null,
                  null,
                ),
                (
                  wildlifeAcresLabel,
                  wildlifeAcres == null ? null : acresLabel(wildlifeAcres),
                  null,
                  null,
                ),
                (ecoregionLabelText, property.ecoregion, null, null),
                (physicalAddressLabel, address.oneLine, null, null),
                (locationLabel, property.locationDescription, null, null),
                (legalDescriptionLabel, property.legalDescription, null, null),
                (
                  highFenceLabel,
                  property.highFence?.label,
                  property.highFence == null ? null : property.highFenceNote,
                  fenceAdvice == null
                      ? null
                      : AdviceView(
                          fenceAdvice,
                          textKey: const ValueKey('high-fence-advice'),
                        ),
                ),
              ],
              // Additional counties are optional: none is no gap.
              optional: const {additionalCountiesLabel},
            ),
            _DistrictDetails(
              property: property,
              accounts: [
                for (final account in accounts)
                  _AccountItem(
                    account: account,
                    counties: counties,
                    directory: directory,
                  ),
              ],
            ),
            _DetailsCard(
              key: const ValueKey('details-card-owners'),
              title: ownersHeading,
              propertyId: property.id,
              rows: const [],
              missingLink: owners.isEmpty
                  ? addOwnersLabel
                  : addMissingLabel([
                      if (owners.any((o) => _mailingAddress(o) == null))
                        mailingAddressLabel,
                      if (owners.any((o) => o.phone == null)) phoneLabel,
                    ]),
              after: [for (final owner in owners) _OwnerItem(owner: owner)],
            ),
            _AnnualReport(property: property),
            // S03-18 AC9, S03-15 AC11: each section has its own heading.
            SectionCard(
              key: const ValueKey('details-card-documents'),
              margin: const EdgeInsets.only(bottom: AppSpace.betweenCards),
              children: [
                // S03-18 AC9: "Documents" after "Photos on this phone".
                PhotoStorageSection(propertyId: property.id),
                PropertyDocumentsSection(
                  propertyId: property.id,
                  propertyName: property.name,
                ),
              ],
            ),
            SectionCard(
              key: const ValueKey('details-card-map'),
              title: mapHeading,
              children: [
                // S03-29 AC19 to AC21.
                MapPointRow(property: property),
                // S04-9 AC6: right after the map point.
                MapIconsRow(propertyId: property.id),
                // S07-5 AC1: right after "Map icons".
                SpeciesRow(propertyId: property.id),
              ],
            ),
            // "Saved imagery" moved to the map's "Layers" (S09-1, R2).
          ],
        ),
      ),
    );
  }
}

/// A row of a details card: its label, its value (null: unset, hidden), a
/// second line and advice.
typedef _Row = (String label, String? value, String? note, Widget? advice);

/// A card of Property details (S09-3, R1): its set rows, then one "Add …"
/// link (S09-3: `addMissingLabel`) for the unset ones, which opens Edit,
/// then [after].
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({
    super.key,
    required this.title,
    required this.propertyId,
    required this.rows,
    this.optional = const {},
    this.missingLink,
    this.after = const [],
  });

  final String title;
  final String propertyId;
  final List<_Row> rows;

  /// Labels whose unset value is no gap, so the link doesn't name them.
  final Set<String> optional;

  /// The link's words when they don't come from [rows] ("Add owners").
  final String? missingLink;
  final List<Widget> after;

  @override
  Widget build(BuildContext context) {
    final missing = [
      for (final (label, value, _, _) in rows)
        if (value == null && !optional.contains(label)) label,
    ];
    final link = missingLink ?? addMissingLabel(missing);
    return SectionCard(
      title: title,
      margin: const EdgeInsets.only(bottom: AppSpace.betweenCards),
      children: [
        for (final (label, value, note, advice) in rows)
          if (value case final shown?)
            _Detail(label, shown, note: note, advice: advice),
        ...after,
        if (link != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: ValueKey('details-add-$title'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => context.push(AppRoutes.editProperty(propertyId)),
              icon: const Icon(Icons.add),
              label: Text(link),
            ),
          ),
      ],
    );
  }
}

/// A section heading.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

/// A label above its value, with an optional second line and advice.
class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value, {this.note, this.advice});

  final String label;
  final String value;
  final String? note;
  final Widget? advice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = this.note;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: theme.textTheme.bodyLarge),
            if (note != null) Text(note, style: theme.textTheme.bodyMedium),
            ?advice,
          ],
        ),
      ),
    );
  }
}

/// An account with its county, highlighted with AC27's advice when its
/// county isn't one of the property's, or it has none while the property
/// has some.
class _AccountItem extends StatelessWidget {
  const _AccountItem({
    required this.account,
    required this.counties,
    required this.directory,
  });

  final AppraisalAccount account;
  final List<String> counties;
  final CountyDirectory? directory;

  @override
  Widget build(BuildContext context) {
    final fips = account.countyFips;
    final name = fips == null ? null : countyNameIn(directory, fips);
    final advice = accountCountyAdvice(
      fips,
      counties: counties,
      countyName: name,
      inForm: false,
    );
    final text = Text(
      accountLabel(account.accountNumber, countyFips: fips, countyName: name),
      style: Theme.of(context).textTheme.bodyLarge,
    );
    if (advice == null) {
      return Padding(padding: const EdgeInsets.only(bottom: 8), child: text);
    }
    return Container(
      key: ValueKey('account-highlight-${account.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.tertiary,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          text,
          AdviceView(advice, textKey: ValueKey('account-advice-${account.id}')),
        ],
      ),
    );
  }
}

/// "Appraisal district" (S03-1 AC4; S09-3 R1: a card): name, website,
/// phone and address, the unset ones behind "Add …", S02-6 AC2's line
/// when the county was picked from the directory, then the account
/// numbers.
class _DistrictDetails extends ConsumerWidget {
  const _DistrictDetails({required this.property, required this.accounts});

  final Property property;
  final List<Widget> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final retrievedOn = switch (ref.watch(countyDirectoryProvider)) {
      AsyncData(:final value) => value.source.retrievedOn,
      _ => null,
    };
    return KeyedSubtree(
      key: const ValueKey('details-district'),
      child: _DetailsCard(
        title: appraisalDistrictHeading,
        propertyId: property.id,
        rows: [
          (districtNameLabel, property.appraisalDistrict, null, null),
          (districtWebsiteLabel, property.appraisalDistrictWebsite, null, null),
          (districtPhoneLabel, property.appraisalDistrictPhone, null, null),
          (districtAddressLabel, property.appraisalDistrictAddress, null, null),
        ],
        after: [
          if (property.countyFips != null && retrievedOn != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                districtSourceLine(formatDate(retrievedOn)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (accounts.isNotEmpty) ...[
            const _Heading(accountNumbersHeading),
            ...accounts,
          ],
        ],
      ),
    );
  }
}

/// "Annual report" (S03-1 AC4, AC5): "Report required", "Due date" (hidden
/// when the report isn't required), and "Visit" with the website while either is
/// unknown.
class _AnnualReport extends ConsumerWidget {
  const _AnnualReport({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final due = switch ((property.reportDueMonth, property.reportDueDay)) {
      (final int month, final int day) when MonthDay.isValid(month, day) =>
        MonthDay(month, day),
      _ => null,
    };
    final website = property.appraisalDistrictWebsite;
    final url = website == null ? null : Uri.tryParse(website.trim());
    final year = ref.watch(propertyShownYearProvider(property.id));
    final showLink =
        url != null &&
        showsDistrictVisitLink(
          required: property.reportRequired,
          due: due,
          website: website,
        );
    final requirementKnown =
        property.reportRequired != ReportRequirement.unknown;
    final showsDue = property.reportRequired != ReportRequirement.notRequired;
    return KeyedSubtree(
      key: const ValueKey('details-annual-report'),
      child: _DetailsCard(
        title: annualReportHeading,
        propertyId: property.id,
        rows: [
          (
            reportRequiredLabel,
            requirementKnown
                ? reportRequiredText(property.reportRequired)
                : null,
            null,
            null,
          ),
          if (showsDue)
            (
              dueDateLabel,
              due == null ? null : reportDueLabel(due),
              null,
              null,
            ),
        ],
        after: [
          if (showLink)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => openLink(context, ref, url),
                child: Text(districtVisitLabel(website!.trim())),
              ),
            ),
          // The report screen for the selected year (S06-7 AC1).
          if (year != null)
            ListTile(
              key: const ValueKey('details-open-annual-report'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.description_outlined),
              title: Text(annualReportTitle(year)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  context.push(AppRoutes.annualReport(property.id, year)),
            ),
        ],
      ),
    );
  }
}

/// An owner: the name, the mailing address on one line or "No mailing
/// address", and the phone or "No phone" (S03-29 AC13).
/// An owner's mailing address on one line, or null when unset.
String? _mailingAddress(PropertyOwner owner) => Address(
  street: owner.mailingStreet,
  city: owner.mailingCity,
  state: owner.mailingState,
  zip: owner.mailingZip,
).oneLine;

class _OwnerItem extends StatelessWidget {
  const _OwnerItem({required this.owner});

  final PropertyOwner owner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final address = _mailingAddress(owner);
    final phone = owner.phone;
    return Padding(
      key: ValueKey('owner-${owner.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(owner.name, style: theme.textTheme.bodyLarge),
            // Unset ones are named in the card's "Add …" link (D09-1).
            if (address != null)
              Text(address, style: theme.textTheme.bodyMedium),
            if (phone != null) Text(phone, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
