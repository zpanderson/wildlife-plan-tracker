import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/year_providers.dart';
import '../../core/catalog/county_directory.dart';
import '../../core/catalog/county_directory_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/annual_report.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/month_day.dart';
import '../../core/domain/property_details_input.dart';
import '../../core/domain/property_input.dart';
import '../../core/domain/report/report_labels.dart';
import '../../core/domain/report_requirement.dart';
import '../../core/map/saved_imagery_section.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/open_link.dart';
import '../../core/catalog/property_location.dart' show districtSourceLine;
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
      // One column, built whole; it scrolls on a small screen (S03-29
      // AC15).
      body: SingleChildScrollView(
        padding: padAboveSystemBar(
          context,
          const EdgeInsets.fromLTRB(16, 8, 16, 32),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Detail(countyLabelText, property.county ?? notSetLabel),
            _Detail(
              additionalCountiesLabel,
              additional.isEmpty
                  ? noneLabel
                  : additional
                        .map((fips) => countyDisplayName(directory, fips))
                        .join(', '),
              note: directoryFailed && additional.isNotEmpty
                  ? countyListFailedMessage
                  : null,
            ),
            _Detail(
              totalAcresLabel,
              totalAcres == null ? notSetLabel : acresLabel(totalAcres),
            ),
            _Detail(
              wildlifeAcresLabel,
              wildlifeAcres == null ? notSetLabel : acresLabel(wildlifeAcres),
            ),
            _Detail(ecoregionLabelText, property.ecoregion ?? notSetLabel),
            _Detail(physicalAddressLabel, address.oneLine ?? notSetLabel),
            _Detail(locationLabel, property.locationDescription ?? notSetLabel),
            _Detail(
              legalDescriptionLabel,
              property.legalDescription ?? notSetLabel,
            ),
            // S03-29 AC19 to AC21.
            MapPointRow(property: property),
            // S04-9 AC6: right after the map point.
            MapIconsRow(propertyId: property.id),
            // S07-5 AC1: right after "Map icons".
            SpeciesRow(propertyId: property.id),
            _Detail(
              highFenceLabel,
              property.highFence?.label ?? notSetLabel,
              note: property.highFence == null ? null : property.highFenceNote,
              advice: fenceAdvice == null
                  ? null
                  : AdviceView(
                      fenceAdvice,
                      textKey: const ValueKey('high-fence-advice'),
                    ),
            ),
            _Heading(accountNumbersHeading),
            if (accounts.isEmpty)
              const _Value(noneLabel)
            else
              for (final account in accounts)
                _AccountItem(
                  account: account,
                  counties: counties,
                  directory: directory,
                ),
            _DistrictDetails(property: property),
            _AnnualReport(property: property),
            _Heading(ownersHeading),
            if (owners.isEmpty)
              const _Value(noOwnersLabel)
            else
              for (final owner in owners) _OwnerItem(owner: owner),
            // S03-15 AC11.
            PhotoStorageSection(propertyId: property.id),
            // S03-18 AC9.
            PropertyDocumentsSection(
              propertyId: property.id,
              propertyName: property.name,
            ),
            // S03-8 AC13 (D03-112). Section 1 orders the additions "Photos
            // on this phone" (S03-15), "Documents" (S03-18), then this.
            SavedImagerySection(inset: 0, propertyId: property.id),
          ],
        ),
      ),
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

/// A line of text in the body style.
class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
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

/// "Appraisal district" (S03-1 AC4): name, website, phone and address,
/// each "Not set" when empty, and S02-6 AC2's line when the county was
/// picked from the directory.
class _DistrictDetails extends ConsumerWidget {
  const _DistrictDetails({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final retrievedOn = switch (ref.watch(countyDirectoryProvider)) {
      AsyncData(:final value) => value.source.retrievedOn,
      _ => null,
    };
    return Column(
      key: const ValueKey('details-district'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading(appraisalDistrictHeading),
        _Detail(districtNameLabel, property.appraisalDistrict ?? notSetLabel),
        _Detail(
          districtWebsiteLabel,
          property.appraisalDistrictWebsite ?? notSetLabel,
        ),
        _Detail(
          districtPhoneLabel,
          property.appraisalDistrictPhone ?? notSetLabel,
        ),
        _Detail(
          districtAddressLabel,
          property.appraisalDistrictAddress ?? notSetLabel,
        ),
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
      ],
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
    return Column(
      key: const ValueKey('details-annual-report'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading(annualReportHeading),
        _Detail(
          reportRequiredLabel,
          reportRequiredText(property.reportRequired),
        ),
        if (property.reportRequired != ReportRequirement.notRequired)
          _Detail(dueDateLabel, reportDueLabel(due)),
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
    );
  }
}

/// An owner: the name, the mailing address on one line or "No mailing
/// address", and the phone or "No phone" (S03-29 AC13).
class _OwnerItem extends StatelessWidget {
  const _OwnerItem({required this.owner});

  final PropertyOwner owner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final address = Address(
      street: owner.mailingStreet,
      city: owner.mailingCity,
      state: owner.mailingState,
      zip: owner.mailingZip,
    ).oneLine;
    return Padding(
      key: ValueKey('owner-${owner.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(owner.name, style: theme.textTheme.bodyLarge),
            Text(
              address ?? noMailingAddressLabel,
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              owner.phone ?? noPhoneLabel,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
