import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/current_property.dart';
import '../../core/catalog/county_directory.dart';
import '../../core/catalog/county_directory_provider.dart';
import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/catalog/property_location.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/property_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/address_lookup.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/high_fence.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/month_day.dart';
import '../../core/domain/number_input.dart';
import '../../core/domain/property_details_input.dart';
import '../../core/domain/property_input.dart';
import '../../core/domain/report_requirement.dart';
import '../../core/platform/address_lookup.dart';
import '../../core/widgets/acreage_notice.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/county_field.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/district_section.dart';
import '../../core/widgets/ecoregion_field.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/more_details.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/system_bar.dart';
import 'account_rows.dart';
import 'additional_counties_field.dart';
import 'address_suggestions.dart';
import 'annual_report_fields.dart';
import 'owner_cards.dart';
import 'property_texts.dart';

/// "Add property" (no [propertyId]) or "Edit property" (S01-7 AC2–AC5,
/// AC9; S03-1 AC1 to AC3; S03-29 AC8 to AC12, AC14, AC26). A full-screen
/// route outside the shell.
class PropertyFormScreen extends ConsumerWidget {
  const PropertyFormScreen({super.key, this.propertyId});

  /// The property to edit; null to add one.
  final String? propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = propertyId;
    if (id == null) {
      return const _PropertyForm(initial: null, owners: [], accounts: []);
    }
    final property = ref.watch(propertyProvider(id));
    final owners = ref.watch(propertyOwnersProvider(id));
    final accounts = ref.watch(appraisalAccountsProvider(id));
    final error = property.error ?? owners.error ?? accounts.error;
    if (property case AsyncValue(hasValue: true, value: null)) {
      return const _MissingProperty();
    }
    if (error != null && !property.hasValue) {
      return _MissingProperty(error: error);
    }
    return switch ((property.value, owners.value, accounts.value)) {
      (final Property found, final ownerRows?, final accountRows?) =>
        _PropertyForm(
          key: ValueKey(found.id),
          initial: found,
          owners: ownerRows,
          accounts: accountRows,
        ),
      _ when error != null => _MissingProperty(error: error),
      _ => Scaffold(
        appBar: AppBar(title: const Text(editPropertyTitle)),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _MissingProperty extends StatelessWidget {
  const _MissingProperty({this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(editPropertyTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            error == null ? propertyMissingMessage : propertyLoadFailedMessage,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _PropertyForm extends ConsumerStatefulWidget {
  const _PropertyForm({
    super.key,
    required this.initial,
    required this.owners,
    required this.accounts,
  });

  final Property? initial;
  final List<PropertyOwner> owners;
  final List<AppraisalAccount> accounts;

  @override
  ConsumerState<_PropertyForm> createState() => _PropertyFormState();
}

class _PropertyFormState extends ConsumerState<_PropertyForm> {
  final _formKey = GlobalKey<FormState>();
  late final _stored = widget.initial == null
      ? null
      : PropertyFields.of(widget.initial!);
  late final _name = TextEditingController(text: widget.initial?.name);

  /// County, district and ecoregion (S02-6).
  late var _location = widget.initial?.location ?? const PropertyLocation();

  /// Whether Sprint 1's ecoregion text was matched to the list yet (AC9).
  var _ecoregionMatched = false;

  /// The location as the form opened, and as matched to the ecoregion list
  /// once it loaded (AC9) while still unchanged: both are the opened value
  /// for "Discard changes?", since the match isn't the user's (S04-22 AC1).
  late final PropertyLocation _openedLocation;
  PropertyLocation? _matchedOpened;
  late final _totalAcres = TextEditingController(
    text: _numberText(widget.initial?.totalAcres),
  );
  late final _wildlifeAcres = TextEditingController(
    text: _numberText(widget.initial?.wildlifeAcres),
  );

  /// The annual report (S03-1).
  late var _reportRequired =
      _stored?.reportRequired ?? ReportRequirement.unknown;
  late int? _dueMonth = _stored?.reportDue?.month;
  late int? _dueDay = _stored?.reportDue?.day;

  /// Additional counties as shown: no repeat, not the County (D16).
  late var _additionalCounties = shownAdditionalCounties(
    _stored?.additionalCounties ?? const [],
    _stored?.countyFips,
  );

  /// The physical address; State is prefilled "TX" with no address
  /// (S03-29 AC8).
  late final _street = TextEditingController(text: _stored?.addressStreet);
  late final _city = TextEditingController(text: _stored?.addressCity);
  late final _state = TextEditingController(
    text: _hasAddress ? _stored?.addressState : defaultAddressState,
  );
  late final _zip = TextEditingController(text: _stored?.addressZip);

  /// The physical address's suggestions, searched within Texas and with
  /// their points (S04-3).
  late final _addressSuggester = AddressSuggester(
    street: _street,
    city: _city,
    state: _state,
    zip: _zip,
    keepPoints: true,
    within: texasLookupBounds,
  );

  /// The phone's address lookup once it has said it is available; null
  /// until then, and for good on a phone without one (S04-3).
  AddressLookup? _lookup;
  late final _locationText = TextEditingController(
    text: _stored?.locationDescription,
  );
  late final _legal = TextEditingController(text: _stored?.legalDescription);
  late HighFence? _highFence = _stored?.highFence;
  late final _highFenceNote = TextEditingController(
    text: _stored?.highFenceNote,
  );

  /// The physical address as cleaned ([cleanAddress]), following its four
  /// fields: what an owner card's box "Mailing address is the property's
  /// address" copies, and, while empty, why the box is disabled (S04-44).
  late final _physical = ValueNotifier(_cleanPhysical());

  /// The owner cards; a card whose saved mailing address is the physical
  /// address opens with its box checked (S04-44 AC4).
  late final _owners = [
    for (final o in widget.owners) OwnerDraft.of(o, property: _physical.value),
  ];

  /// The accounts, a stored account with no county preset to the County
  /// when there is one (section 1).
  late final _accounts = [
    for (final account in widget.accounts)
      AccountDraft.of(account)..county ??= _location.countyFips,
  ];

  /// Total and wildlife acres, each checked again when the other changes
  /// (S02-7 AC6, S02-8).
  final _totalKey = GlobalKey<FormFieldState<String>>();
  final _wildlifeKey = GlobalKey<FormFieldState<String>>();

  /// The form's life: its inputs, Save and leaving (D42, S05-19). While
  /// Save runs, Back and a tapped reminder say "Saving… The form closes
  /// when it's saved." (S04-34 AC10); once it has saved, "Discard
  /// changes?" doesn't ask (S04-22). "Discard" stops the lookups.
  late final _session = FormSession(inputs: _inputs, discard: _stopLookups);

  bool get _hasAddress {
    final stored = _stored;
    return stored != null &&
        (stored.addressStreet != null ||
            stored.addressCity != null ||
            stored.addressState != null ||
            stored.addressZip != null);
  }

  static String _numberText(double? value) =>
      value == null ? '' : formatNumber(value);

  bool get _isEdit => widget.initial != null;

  AccountCounties get _accountCounties => (
    countyFips: _location.countyFips,
    counties: accountCounties(
      countyFips: _location.countyFips,
      additionalCounties: _additionalCounties,
    ),
  );

  Address _cleanPhysical() => cleanAddress(
    street: _street.text,
    city: _city.text,
    state: _state.text,
    zip: _zip.text,
  );

  /// The physical address's fields changed, by typing or a pick.
  void _physicalEdited() => _physical.value = _cleanPhysical();

  /// The physical address changed once cleaned: each owner card with its
  /// box checked follows it, as a pick fills fields (no pause, no lookup),
  /// and its Name is checked again, since the copied values count as typed
  /// on the card (S04-44 AC2, AC6, AC7).
  void _followPhysical() {
    for (final owner in _owners) {
      if (!owner.atProperty.value) continue;
      owner.follow(_physical.value);
      owner.nameKey.currentState?.validate();
    }
  }

  @override
  void initState() {
    super.initState();
    _openedLocation = _location;
    for (final controller in [_street, _city, _state, _zip]) {
      controller.addListener(_physicalEdited);
    }
    _physical.addListener(_followPhysical);
    // Asked once when the form opens; it sends nothing (S04-3's notes).
    // Nothing is looked up until the user edits an address (D23).
    final lookup = ref.read(addressLookupProvider);
    lookup.isAvailable().then((available) {
      if (!mounted || !available) return;
      _lookup = lookup;
      for (final suggester in _suggesters) {
        suggester.lookup = lookup;
      }
    }, onError: (Object _) {});
  }

  /// Every address's suggestions: the physical address's, then each
  /// owner card's.
  Iterable<AddressSuggester> get _suggesters => [
    _addressSuggester,
    for (final owner in _owners) owner.suggester,
  ];

  @override
  void dispose() {
    _session.dispose();
    _addressSuggester.dispose();
    _physical.dispose();
    for (final controller in [
      _name,
      _totalAcres,
      _wildlifeAcres,
      _street,
      _city,
      _state,
      _zip,
      _locationText,
      _legal,
      _highFenceNote,
    ]) {
      controller.dispose();
    }
    for (final owner in _owners) {
      owner.dispose();
    }
    for (final account in _accounts) {
      account.dispose();
    }
    super.dispose();
  }

  /// Save: one at a time, and none once the form is closing. Busy from
  /// the tap until the save ends, so Back and a tapped reminder say
  /// "Saving…" instead of asking (S04-34 AC10). Only the write is caught:
  /// the form stays open with its values, and Save can be tapped again
  /// (S04-34 AC9). What follows a saved write is as before.
  Future<void> _save() {
    final router = GoRouter.of(context);
    return _session.save(
      // Every error shows, and the first is brought into view (S02-7 AC7).
      check: _check,
      write: _write,
      refused: propertySaveFailedMessage,
      onRefused: _resumeLookups,
      done: (property) async {
        if (!_isEdit) {
          // The save goes on until Home shows the new property: until then
          // the form stays busy and registered, so a tapped reminder whose
          // route is pushed is dropped rather than replaced by the `go`
          // (S04-47 AC2, observation 103). If it throws, the form has left
          // all the same (S04-22).
          await selectCurrentProperty(ref, property.id);
          _session.leave();
          router.go(AppRoutes.home);
          return;
        }
        // Saved: Back no longer asks, and the form isn't registered
        // (S04-22).
        _session.leave();
        if (router.canPop()) {
          // Back to where Edit was opened: Home or Property details (S03-1
          // AC6).
          router.pop();
        } else {
          router.go(AppRoutes.home);
        }
      },
    );
  }

  Future<Property> _write() async {
    // Save never waits on a lookup, and an answer arriving afterwards
    // changes nothing (S04-3 AC6).
    for (final suggester in _suggesters) {
      suggester.close();
    }
    final address = cleanAddress(
      street: _street.text,
      city: _city.text,
      state: _state.text,
      zip: _zip.text,
    );
    final (month, day) = (_dueMonth, _dueDay);
    final stored = _stored;
    final addressPoint = _addressPoint(address);
    // Start from the saved property, so fields this form doesn't show are
    // kept.
    final fields = (stored ?? const PropertyFields(name: '')).copyWith(
      name: _name.text.trim(),
      county: _location.county,
      countyFips: _location.countyFips,
      appraisalDistrict: _location.district,
      appraisalDistrictWebsite: _location.districtWebsite,
      appraisalDistrictPhone: _location.districtPhone,
      appraisalDistrictAddress: _location.districtAddress,
      totalAcres: readPositiveNumber(_totalAcres.text).value,
      wildlifeAcres: readPositiveNumber(_wildlifeAcres.text).value,
      ecoregion: _location.ecoregion,
      ecoregionKey: _location.ecoregionKey,
      reportRequired: _reportRequired,
      reportDue: month != null && day != null ? MonthDay(month, day) : null,
      additionalCounties: _additionalCounties,
      addressStreet: address.street,
      addressCity: address.city,
      addressState: address.state,
      addressZip: address.zip,
      addressPoint: addressPoint,
      locationDescription: cleanMultiline(_locationText.text),
      legalDescription: cleanMultiline(_legal.text),
      highFence: _highFence,
      highFenceNote: cleanMultiline(_highFenceNote.text),
    );
    final counties = _accountCounties;
    return ref
        .read(propertyServiceProvider)
        .save(
          propertyId: widget.initial?.id,
          fields: fields,
          owners: [for (final owner in _owners) ?owner.toFields()],
          accounts: [
            for (final account in _accounts)
              ?accountFieldsOf(account, counties),
          ],
        );
  }

  /// The point saved with [address], the physical address as cleaned
  /// (S04-2 AC5): kept while the address stays in its place, none once it
  /// moves or is cleared; a suggestion picked in this edit brings its own
  /// (S04-3 AC5).
  GeoPoint? _addressPoint(Address address) {
    final stored = _stored;
    return addressPointOnSave(
      stored: Address(
        street: stored?.addressStreet,
        city: stored?.addressCity,
        state: stored?.addressState,
        zip: stored?.addressZip,
      ),
      storedPoint: stored?.addressPoint,
      saved: address,
      picked: _addressSuggester.picked,
    );
  }

  /// The form's raw inputs for "Discard changes?" (D31, S04-22 AC1): what
  /// Save writes, each text as typed. The address's point is the one Save
  /// would write, so a picked suggestion that moves it is a change (the
  /// suggestions are listened to). A blank owner card or account row,
  /// which Save drops, isn't listed, but its fields are listened to.
  ///
  /// Each part is one entry, so a later input is one more entry here; an
  /// owner card's are in [OwnerDraft.inputs].
  List<Object?> _inputs() {
    final counties = _accountCounties;
    return [
      _name,
      _location == _matchedOpened ? _openedLocation : _location,
      _additionalCounties,
      _reportRequired,
      _dueMonth,
      _dueDay,
      _totalAcres,
      _wildlifeAcres,
      _street,
      _city,
      _state,
      _zip,
      FormInput(
        _addressPoint(
          cleanAddress(
            street: _street.text,
            city: _city.text,
            state: _state.text,
            zip: _zip.text,
          ),
        ),
        listenables: [_addressSuggester],
      ),
      _locationText,
      _legal,
      _highFence,
      _highFenceNote,
      FormInput(
        [
          for (final account in _accounts)
            if (accountFieldsOf(account, counties) != null)
              (
                id: account.id,
                number: account.number.text,
                county: effectiveCounty(account, counties),
              ),
        ],
        listenables: [for (final account in _accounts) account.number],
      ),
      FormInput(
        [for (final owner in _owners) ?owner.inputs()],
        listenables: [
          for (final owner in _owners) ...[...owner.texts, owner.atProperty],
        ],
      ),
    ];
  }

  /// "Discard" was chosen, from Back or a notification: the form is
  /// leaving, so no lookup is asked from now on, as after Save (S04-3 AC6).
  Future<void> _stopLookups() async {
    for (final suggester in _suggesters) {
      suggester.close();
    }
  }

  /// Save's write was refused (S05-24, S04-34 AC9): the form stays open
  /// with its values, so its address suggestions work again. Each
  /// suggester reopens before it is given the lookup and whether it is
  /// held, since both setters do nothing while it is closed: the next edit
  /// of an address asks after the pause as before Save (S04-3), an owner
  /// card whose box is checked asks nothing (S04-44), and a lookup Save
  /// cut short is asked once more (v0.4.0 observation 139).
  void _resumeLookups() {
    if (!mounted) return;
    _addressSuggester
      ..reopen()
      ..lookup = _lookup;
    for (final owner in _owners) {
      owner.suggester
        ..reopen()
        ..lookup = _lookup
        ..held = owner.atProperty.value;
    }
  }

  /// The user changed the physical address's [part] (S04-3 AC1, D04-5).
  void _addressEdited(AddressPart part) => _addressSuggester.userEdited(part);

  void _setLocation(PropertyLocation location) {
    final countyChanged = location.countyFips != _location.countyFips;
    setState(() {
      _location = location;
      // The County leaves Additional counties (S03-29 AC11).
      _additionalCounties = withoutCounty(
        _additionalCounties,
        location.countyFips,
      );
    });
    if (countyChanged) _recheckAccounts();
  }

  void _setAdditionalCounties(List<String> counties) {
    setState(() => _additionalCounties = counties);
    _recheckAccounts();
  }

  /// Checks the account rows the user has changed again once this frame is
  /// built: repeats are per county, so a row's error follows another row's
  /// number or county, the County and Additional counties (S03-29's notes).
  /// Rows the user hasn't touched stay quiet until Save (S02-7 AC5).
  void _recheckAccounts() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final account in _accounts) {
        if (account.touched) account.numberKey.currentState?.validate();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ecoregions = ref.watch(ecoregionDataProvider).value;
    if (ecoregions != null && !_ecoregionMatched) {
      _ecoregionMatched = true;
      final opened = _location == _openedLocation;
      _location = _location.matchEcoregionText(ecoregions);
      if (opened) _matchedOpened = _location;
    }
    final directory = ref.watch(countyDirectoryProvider).value;
    final title = _isEdit ? editPropertyTitle : addPropertyTitle;
    final fenceAdvice = highFenceAdvice(_highFence, _highFenceNote.text);
    // Back asks before it drops a change (D31, S04-22 AC1).
    return DiscardGuard(
      session: _session,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        // Each field checks itself as the user types (S02-7 AC5); a
        // form-level mode would check every field once any one changed.
        // Save is in the bottom bar (S08-2, L1).
        bottomNavigationBar: BottomActionBar(
          label: saveLabel,
          onPressed: _save,
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: padAboveSystemBar(
              context,
              const EdgeInsets.fromLTRB(8, 16, 8, 16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // S09-4 (R3): the cards of Property details (S09-3); Land
                // open, the others fold, each open when it holds something
                // or has an error.
                SectionCard(
                  key: const ValueKey('property-form-land'),
                  title: landHeading,
                  margin: const EdgeInsets.only(bottom: AppSpace.betweenCards),
                  padding: _cardPadding,
                  outlined: false,
                  children: [
                    _field(
                      _name,
                      nameLabel,
                      validator: propertyNameError,
                      capitalization: TextCapitalization.words,
                    ),
                    CountyField(location: _location, onChanged: _setLocation),
                    AdditionalCountiesField(
                      counties: _additionalCounties,
                      countyFips: _location.countyFips,
                      onAdd: (county) => _setAdditionalCounties([
                        ..._additionalCounties,
                        county.fips,
                      ]),
                      onRemove: (fips) => _setAdditionalCounties([
                        for (final code in _additionalCounties)
                          if (code != fips) code,
                      ]),
                    ),
                    _field(
                      _totalAcres,
                      totalAcresLabel,
                      fieldKey: _totalKey,
                      validator: (text) => acreageErrors(
                        totalAcres: text,
                        wildlifeAcres: _wildlifeAcres.text,
                      ).total,
                      number: true,
                      onChanged: (_) => _wildlifeKey.currentState?.validate(),
                    ),
                    _field(
                      _wildlifeAcres,
                      wildlifeAcresLabel,
                      fieldKey: _wildlifeKey,
                      validator: (text) => acreageErrors(
                        totalAcres: _totalAcres.text,
                        wildlifeAcres: text,
                      ).wildlife,
                      number: true,
                      // The minimum acreage note follows the typing (S02-8 AC6).
                      helper: acreageNoticeFor(
                        ref,
                        wildlifeAcres: _wildlifeAcres.text,
                        ecoregionKey: _location.ecoregionKey,
                      ),
                      onChanged: (_) {
                        setState(() {});
                        _totalKey.currentState?.validate();
                      },
                    ),
                    EcoregionField(
                      location: _location,
                      onChanged: _setLocation,
                    ),
                    const SizedBox(height: 8),
                    _heading(whereHeading),
                    // Suggestions show under the part typed in (D04-5); the notice
                    // stays under the State and ZIP row (S04-3 AC7).
                    AddressSuggestionsSlot(
                      suggester: _addressSuggester,
                      part: AddressPart.street,
                      field: _field(
                        _street,
                        streetAddressLabel,
                        validator: streetError,
                        capitalization: TextCapitalization.words,
                        onChanged: (_) => _addressEdited(AddressPart.street),
                      ),
                    ),
                    AddressSuggestionsSlot(
                      suggester: _addressSuggester,
                      part: AddressPart.city,
                      field: _field(
                        _city,
                        cityLabel,
                        validator: cityError,
                        capitalization: TextCapitalization.words,
                        onChanged: (_) => _addressEdited(AddressPart.city),
                      ),
                    ),
                    AddressSuggestionsSlot(
                      suggester: _addressSuggester,
                      part: AddressPart.stateZip,
                      field: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _field(
                              _state,
                              stateLabel,
                              validator: stateError,
                              capitalization: TextCapitalization.characters,
                              onChanged: (_) =>
                                  _addressEdited(AddressPart.stateZip),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: _field(
                              _zip,
                              zipLabel,
                              validator: zipError,
                              keyboard: TextInputType.number,
                              onChanged: (_) =>
                                  _addressEdited(AddressPart.stateZip),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AddressLookupNotice(suggester: _addressSuggester),
                    _field(
                      _locationText,
                      locationLabel,
                      validator: locationDescriptionError,
                      multiline: true,
                      helper: const Text(locationHelper, maxLines: 4),
                    ),
                    _field(
                      _legal,
                      legalDescriptionLabel,
                      validator: legalDescriptionError,
                      multiline: true,
                      helper: const Text(legalDescriptionHelper, maxLines: 3),
                    ),
                    _heading(highFenceLabel),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SegmentedButton<HighFence>(
                        key: const ValueKey('high-fence'),
                        segments: [
                          for (final value in HighFence.values)
                            ButtonSegment(
                              value: value,
                              label: Text(value.label),
                            ),
                        ],
                        selected: {?_highFence},
                        emptySelectionAllowed: true,
                        showSelectedIcon: false,
                        // Tapping the chosen one clears it (S03-29 AC8).
                        onSelectionChanged: (selected) => setState(
                          () => _highFence = selected.isEmpty
                              ? null
                              : selected.single,
                        ),
                      ),
                    ),
                    _field(
                      _highFenceNote,
                      highFenceNoteLabel,
                      validator: highFenceNoteError,
                      multiline: true,
                      helper: fenceAdvice == null
                          ? null
                          : AdviceView(
                              fenceAdvice,
                              textKey: const ValueKey('high-fence-advice'),
                            ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
                _fold(
                  'propertyDistrict',
                  appraisalDistrictHeading,
                  openAtStart:
                      _accounts.isNotEmpty ||
                      _stored?.appraisalDistrict != null,
                  children: [
                    DistrictSection(location: _location, showHeading: false),
                    const SizedBox(height: 8),
                    AccountRows(
                      accounts: _accounts,
                      property: _accountCounties,
                      directory: directory,
                      onAdd: () => setState(
                        // A new row is preset to the County (section 1).
                        () => _accounts.add(
                          AccountDraft(county: _location.countyFips),
                        ),
                      ),
                      onRemove: (index) {
                        setState(() => _accounts.removeAt(index).dispose());
                        _recheckAccounts();
                      },
                      onCountyChanged: (index, county) {
                        setState(
                          () => _accounts[index]
                            ..county = county
                            ..touched = true,
                        );
                        _recheckAccounts();
                      },
                      onNumberChanged: (index) {
                        setState(() => _accounts[index].touched = true);
                        _recheckAccounts();
                      },
                    ),
                  ],
                ),
                _fold(
                  'propertyOwners',
                  ownersHeading,
                  openAtStart: _owners.isNotEmpty,
                  children: [
                    OwnerCards(
                      showHeading: false,
                      owners: _owners,
                      propertyAddress: _physical,
                      onAdd: () => setState(
                        () => _owners.add(
                          OwnerDraft()..suggester.lookup = _lookup,
                        ),
                      ),
                      onRemove: (index) =>
                          setState(() => _owners.removeAt(index).dispose()),
                      onMoveUp: (index) => setState(
                        () =>
                            _owners.insert(index - 1, _owners.removeAt(index)),
                      ),
                      onChanged: () => setState(() {}),
                    ),
                  ],
                ),
                _fold(
                  'propertyReport',
                  annualReportHeading,
                  openAtStart:
                      _reportRequired != ReportRequirement.unknown ||
                      _dueMonth != null,
                  children: [
                    AnnualReportFields(
                      showHeading: false,
                      required: _reportRequired,
                      month: _dueMonth,
                      day: _dueDay,
                      suggestion: _suggestedDue(directory),
                      onRequiredChanged: (value) =>
                          setState(() => _reportRequired = value),
                      onDueChanged: (month, day) => setState(() {
                        _dueMonth = month;
                        _dueDay = day;
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The form's sections' inner space: with the form's 8 dp edge, its
  /// fields keep the 16 dp from the screen's edge they had before the
  /// sections, and so their width (S09-4). The sections have no card
  /// outline (QA Sprint 9 round 1: outlines inside outlines looked doubled).
  static const _cardPadding = EdgeInsets.fromLTRB(8, 16, 8, 8);

  /// Whether every fold opens: a Save found an error (S09-4), so the field
  /// with it can be shown.
  var _foldsForced = false;

  /// A card that folds (S09-4, R3): its heading row opens and closes it,
  /// remembered on this phone (`moreDetails.<form>`); it opens when it
  /// holds something ([openAtStart]) and after a Save found an error.
  Widget _fold(
    String form,
    String title, {
    required bool openAtStart,
    required List<Widget> children,
  }) => SectionCard(
    key: ValueKey('property-form-$form'),
    margin: const EdgeInsets.only(bottom: AppSpace.betweenCards),
    padding: _cardPadding,
    outlined: false,
    children: [
      RememberedMoreDetails(
        form: form,
        label: title,
        openAtStart: openAtStart,
        forceOpen: _foldsForced,
        toggleKey: ValueKey('property-form-$form-toggle'),
        fieldsKey: ValueKey('property-form-$form-fields'),
        children: children,
      ),
    ],
  );

  /// Save's check (S02-7 AC7): with an error in a closed card, every card
  /// opens first, so the error can be brought into view (S09-4).
  Future<bool> _check() async {
    final form = _formKey.currentState!;
    if (!_foldsForced && form.validateGranularly().isNotEmpty) {
      // Open every fold, then bring the first error into view once it
      // shows. The check waits for both, so Save stays busy ("Saving…",
      // S04-34 AC10) until the error is in view. The form hasn't left
      // here, so this is no wait after leaving (D05-1).
      setState(() => _foldsForced = true);
      final built = Completer<void>();
      WidgetsBinding.instance.addPostFrameCallback((_) => built.complete());
      await built.future;
      final shown = _formKey.currentState;
      if (!mounted || shown == null) return false;
      return validateAndReveal(shown);
    }
    return validateAndReveal(form);
  }

  /// The county list's suggested due date for the County, if any (S03-1
  /// AC3).
  MonthDay? _suggestedDue(CountyDirectory? directory) {
    final fips = _location.countyFips;
    if (fips == null || directory == null) return null;
    return directory.byFips(fips)?.suggestedReportDue;
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    String? Function(String text)? validator,
    bool number = false,
    bool multiline = false,
    TextInputType? keyboard,
    TextCapitalization capitalization = TextCapitalization.none,
    GlobalKey<FormFieldState<String>>? fieldKey,
    ValueChanged<String>? onChanged,
    Widget? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        autovalidateMode: AutovalidateMode.onUserInteraction,
        key: fieldKey,
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          errorMaxLines: 3,
          helper: helper,
        ),
        validator: validator == null ? null : (text) => validator(text ?? ''),
        keyboardType: multiline
            ? TextInputType.multiline
            : keyboard ??
                  (number
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : TextInputType.text),
        minLines: multiline ? 2 : null,
        maxLines: multiline ? null : 1,
        textCapitalization: multiline
            ? TextCapitalization.sentences
            : capitalization,
        textInputAction: multiline
            ? TextInputAction.newline
            : TextInputAction.next,
      ),
    );
  }
}
