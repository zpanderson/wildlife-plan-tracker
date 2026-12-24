import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/app/import_steps.dart';
import '../../core/app/plan_reading_providers.dart';
import '../../core/catalog/catalog.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/catalog/county_directory.dart';
import '../../core/catalog/county_directory_provider.dart';
import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/plan_import_service.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/appraisal_account_repository.dart';
import '../../core/data/repositories/plan_repository.dart';
import '../../core/data/repositories/property_owner_repository.dart';
import '../../core/data/repositories/property_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/ecoregion.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/plan_reading/plan_answers.dart' show PlanReadBy;
import '../../core/domain/plan_reading/plan_form.dart';
import '../../core/domain/plan_reading/plan_offers.dart';
import '../../core/domain/plan_reading/plan_reading.dart';
import '../../core/domain/plan_reading/plan_reading_texts.dart';
import '../../core/domain/practice_input.dart';
import '../../core/domain/practice_unit.dart';
import '../../core/domain/property_input.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/form_validation.dart';
import '../../core/widgets/more_details.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/system_bar.dart';
import 'wizard_draft.dart';

/// "From your plan" (S14-4; plan-reading design 6.1; D94, D96): every
/// value the attached file [documentId] gives, or all the page photos when
/// it is one, grouped as the wizard's
/// steps are, each with the plan's words and where they are on the form.
/// "Use these" saves the ticked ones and pops with what was saved; until
/// then nothing is.
class PlanReadingScreen extends ConsumerWidget {
  const PlanReadingScreen({
    super.key,
    required this.propertyId,
    required this.documentId,
    this.mode = WizardMode.importPlan,
  });

  final String propertyId;
  final String documentId;
  final WizardMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(wizardDraftProvider(mode, propertyId));
    if (draft.hasValue && draft.value == null) return const _Message();
    final draftId = draft.value?.id;
    final documents = draftId == null
        ? null
        : ref.watch(planDocumentsProvider(draftId)).value;
    final document = documents?.where((d) => d.id == documentId).firstOrNull;
    if (documents != null && document == null) return const _Message();
    final reading = document == null
        ? null
        : isPlanPhoto(document)
        ? ref.watch(planPhotosReadingProvider(draftId!))
        : ref.watch(planFileReadingProvider(planFileRef(document)));
    if (reading != null && (reading.hasValue || reading.hasError)) {
      if (reading.value?.outcome != PlanReadOutcome.read) {
        return const _Message();
      }
    }
    final loaded = (
      draft: draft.value,
      reading: reading?.value,
      practices: draftId == null
          ? null
          : ref.watch(practicesProvider(draftId)).value,
      property: ref.watch(propertyProvider(propertyId)).value,
      owners: ref.watch(propertyOwnersProvider(propertyId)).value,
      accounts: ref.watch(appraisalAccountsProvider(propertyId)).value,
      catalog: ref.watch(catalogProvider).value,
      counties: ref.watch(countyDirectoryProvider).value,
      ecoregions: ref.watch(ecoregionDataProvider).value,
    );
    if (loaded case (
      draft: final draft?,
      reading: final reading?,
      practices: final practices?,
      property: final property?,
      owners: final owners?,
      accounts: final accounts?,
      catalog: final catalog?,
      counties: final counties?,
      ecoregions: final ecoregions?,
    )) {
      return _ReadingForm(
        draft: draft,
        reading: reading,
        practices: practices,
        property: property,
        owners: owners,
        accounts: accounts,
        catalog: catalog,
        counties: counties,
        ecoregions: ecoregions,
      );
    }
    return const _Message(loading: true);
  }
}

class _Message extends StatelessWidget {
  const _Message({this.loading = false});

  final bool loading;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(readFromPlanTitle)),
    body: Center(
      child: loading
          ? const CircularProgressIndicator()
          : const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                "This file isn't a plan form the app can read, or it is no "
                'longer attached.',
                textAlign: TextAlign.center,
              ),
            ),
    ),
  );
}

class _ReadingForm extends ConsumerStatefulWidget {
  const _ReadingForm({
    required this.draft,
    required this.reading,
    required this.practices,
    required this.property,
    required this.owners,
    required this.accounts,
    required this.catalog,
    required this.counties,
    required this.ecoregions,
  });

  final PlanVersion draft;
  final PlanReading reading;
  final List<PlannedPractice> practices;
  final Property property;
  final List<PropertyOwner> owners;
  final List<AppraisalAccount> accounts;
  final Catalog catalog;
  final CountyDirectory counties;
  final EcoregionData ecoregions;

  @override
  ConsumerState<_ReadingForm> createState() => _ReadingFormState();
}

class _ReadingFormState extends ConsumerState<_ReadingForm> {
  /// The plan beside what is entered, compared once: nothing can change
  /// under this screen but by its own save.
  late final _offers = PlanOffers(widget.reading, _held());
  late final PlanChoices _choices = _offers.start;

  /// The practices "None of these" was picked for.
  final _none = Set<ReadPractice>.identity();
  var _alsoOpen = false;
  var _saving = false;

  /// The rows, to bring the first one with a problem into view.
  final _rows = Map<Object, GlobalKey>.identity();

  PlanForm get _form => widget.reading.form!;

  PlanHeld _held() {
    final property = PropertyFields.of(widget.property);
    final draft = widget.draft;
    return PlanHeld(
      propertyName: property.name,
      county: property.county,
      countyFips: property.countyFips,
      additionalCounties: property.additionalCounties,
      totalAcres: property.totalAcres,
      wildlifeAcres: property.wildlifeAcres,
      ecoregion: property.ecoregion,
      ecoregionKey: property.ecoregionKey,
      locationDescription: property.locationDescription,
      legalDescription: property.legalDescription,
      highFence: property.highFence,
      highFenceNote: property.highFenceNote,
      accountNumbers: [for (final a in widget.accounts) a.accountNumber],
      owners: [
        for (final owner in widget.owners)
          HeldOwner(
            id: owner.id,
            name: owner.name,
            street: owner.mailingStreet,
            city: owner.mailingCity,
            state: owner.mailingState,
            zip: owner.mailingZip,
            phone: owner.phone,
          ),
      ],
      startYear: draft.startYear,
      endYear: draft.endYear,
      targetSpecies: draft.targetSpecies,
      preparer: draft.preparer,
      preparedByOwner: draft.preparedByOwner,
      activities: draft.activities,
      practices: [
        for (final practice in widget.practices)
          HeldPractice(
            id: practice.id,
            activity: practice.activity,
            catalogKey: practice.catalogKey,
            targetAmount: practice.targetAmount,
            unit: practice.unit,
          ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // "Use these"

  Future<void> _use() async {
    if (_saving) return;
    final use = _offers.use(_choices);
    if (use.problems.isNotEmpty) {
      await _reveal(use.problems.keys);
      return;
    }
    if (use.missingActivities.isNotEmpty &&
        await _askActivities(use.missingActivities) != true) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final used = await _save(use);
      router.pop(used);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text(planUseFailedMessage)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reveal(Iterable<Object> problems) async {
    final first = _rows.entries
        .where((row) => problems.any((p) => identical(p, row.key)))
        .map((row) => row.value.currentContext)
        .nonNulls
        .firstOrNull;
    if (first == null) return;
    await Scrollable.ensureVisible(
      first,
      alignment: 0.2,
      duration: const Duration(milliseconds: 200),
    );
  }

  /// The Activities step deletes practices under an activity that isn't
  /// ticked, so they are never saved without it.
  Future<bool?> _askActivities(List<Activity> missing) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(addActivitiesQuestion(missing.length)),
      content: Text(addActivitiesText([for (final a in missing) a.label])),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Go back'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Add and use'),
        ),
      ],
    ),
  );

  Future<({Property property, PlanVersion draft})> _save(PlanUse use) {
    final after = use.after;
    final property = PropertyFields.of(widget.property);
    var location = widget.property.location;
    if (after.countyFips case final fips? when fips != property.countyFips) {
      location = location.pickCounty(widget.counties.byFips(fips)!);
    }
    if (after.ecoregionKey case final key? when key != property.ecoregionKey) {
      location = location.chooseEcoregion(widget.ecoregions.byKey(key));
    }
    final counties = accountCounties(
      countyFips: after.countyFips,
      additionalCounties: after.additionalCounties,
    );
    final byId = {for (final p in widget.practices) p.id: p};
    return ref
        .read(planReadingServiceProvider)
        .use(
          widget.draft.id,
          property: property.copyWith(
            name: after.propertyName,
            county: location.county,
            countyFips: location.countyFips,
            appraisalDistrict: location.district,
            appraisalDistrictWebsite: location.districtWebsite,
            appraisalDistrictPhone: location.districtPhone,
            appraisalDistrictAddress: location.districtAddress,
            totalAcres: after.totalAcres,
            ecoregion: location.ecoregion,
            ecoregionKey: location.ecoregionKey,
            additionalCounties: after.additionalCounties,
            locationDescription: after.locationDescription,
            legalDescription: after.legalDescription,
            highFence: after.highFence,
            highFenceNote: after.highFenceNote,
          ),
          owners: [
            for (final owner in after.owners)
              OwnerFields(
                id: owner.id,
                name: owner.name,
                mailingStreet: owner.street,
                mailingCity: owner.city,
                mailingState: owner.state,
                mailingZip: owner.zip,
                phone: owner.phone,
              ),
          ],
          accounts: [
            for (final account in widget.accounts) AccountFields.of(account),
            for (final number in after.accountNumbers.skip(
              widget.accounts.length,
            ))
              AccountFields(
                number: number,
                countyFips: accountRowCounty(
                  null,
                  countyFips: after.countyFips,
                  counties: counties,
                ),
              ),
          ],
          step: PropertyStepValues(
            county: location.county,
            countyFips: location.countyFips,
            appraisalDistrict: location.district,
            appraisalDistrictWebsite: location.districtWebsite,
            appraisalDistrictPhone: location.districtPhone,
            appraisalDistrictAddress: location.districtAddress,
            totalAcres: after.totalAcres,
            wildlifeAcres: after.wildlifeAcres,
            ecoregion: location.ecoregion,
            ecoregionKey: location.ecoregionKey,
            startYear: after.startYear,
            endYear: after.endYear,
            targetSpecies: after.targetSpecies,
            preparer: after.preparer,
            preparedByOwner: after.preparedByOwner,
          ),
          activities: {...after.activities, ...use.missingActivities},
          added: [for (final practice in use.added) _added(practice)],
          changed: {
            for (final MapEntry(key: id, value: amount) in use.amounts.entries)
              id: _changed(byId[id]!, amount),
          },
        );
  }

  /// A new practice as "Add from catalog" starts it, with the plan's
  /// amount.
  PracticeFields _added(ChosenPractice practice) {
    final entry = widget.catalog.byKey(practice.catalogKey)!;
    return PracticeFields(
      activity: practice.activity,
      catalogKey: entry.key,
      description: entry.name,
      unit: practice.amount?.unit ?? entry.defaultUnit,
      targetAmount: practice.amount?.value,
      window: entry.defaultWindow,
      frequency: entry.defaultFrequency,
    );
  }

  PracticeFields _changed(PlannedPractice practice, ReadAmount amount) =>
      PracticeFields(
        activity: practice.activity,
        catalogKey: practice.catalogKey,
        description: practice.description,
        unit: amount.unit,
        targetAmount: amount.value,
        location: practice.location,
        years: practice.years,
        window: practice.window,
        frequency: practice.frequency,
      );

  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reading = widget.reading;
    final use = _offers.use(_choices);
    List<Widget> rows(bool Function(PlanField field) shows) => [
      for (final offer in _offers.values)
        if (shows(offer.read.target)) _valueRow(offer, use),
    ];
    final property = rows(propertyStepPlanFields.contains);
    final activities = rows((f) => f == PlanField.planActivities);
    final details = rows(
      (f) =>
          f != PlanField.planActivities && !propertyStepPlanFields.contains(f),
    );
    final empty = _offers.values.isEmpty && _offers.practices.isEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text(readFromPlanTitle)),
      bottomNavigationBar: BottomActionBar(
        label: usePlanLabel,
        buttonKey: const ValueKey('use-plan'),
        onPressed: use.isEmpty || _saving ? null : _use,
      ),
      body: SingleChildScrollView(
        padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              empty ? nothingFoundText : readFromPlanText,
              style: theme.bodyText,
            ),
            if (reading.unplaced.isNotEmpty ||
                reading.partsNotRead.isNotEmpty ||
                reading.partsPartlyRead.isNotEmpty ||
                reading.pagesNotRead.isNotEmpty)
              _unplaced(theme),
            if (property.isNotEmpty) _section(importStepTitles[1], property),
            if (activities.isNotEmpty || reading.mismatches.isNotEmpty)
              _section(importStepTitles[2], [
                if (reading.mismatches.isNotEmpty)
                  FieldWarning(
                    mismatchText([for (final a in reading.mismatches) a.label]),
                  ),
                ...activities,
              ]),
            if (_offers.practices.isNotEmpty)
              _section(importStepTitles[3], [
                Text(practicesReadText, style: theme.secondaryText),
                for (final activity in Activity.values)
                  if (_offers.practices.any(
                    (o) => o.read.activity == activity,
                  )) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.l),
                      child: Semantics(
                        header: true,
                        child: Text(
                          activity.label,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ),
                    for (final offer in _offers.practices)
                      if (offer.read.activity == activity)
                        _practiceRow(offer, use),
                  ],
              ]),
            if (details.isNotEmpty)
              _section(propertyDetailsHeading, [
                Text(propertyDetailsText, style: theme.secondaryText),
                ...details,
              ]),
            if (reading.alsoWritten.isNotEmpty) _alsoWritten(theme),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => SectionCard(
    title: title,
    margin: const EdgeInsets.only(top: AppSpace.betweenCards),
    children: children,
  );

  /// What the reader couldn't read as an answer (D14-2): first and never
  /// folded, since the app may have a field for it.
  Widget _unplaced(ThemeData theme) {
    final PlanReading(
      :unplaced,
      :partsNotRead,
      :partsPartlyRead,
      :pagesNotRead,
    ) = widget.reading;
    return SectionCard(
      key: const ValueKey('not-read'),
      title: unplacedHeading,
      margin: const EdgeInsets.only(top: AppSpace.betweenCards),
      children: [
        for (final text in pagesNotReadTexts(pagesNotRead)) FieldWarning(text),
        if (partsNotRead.isNotEmpty)
          FieldWarning(
            partsNotReadText(
              partsNotRead,
              inScan: widget.reading.readBy == PlanReadBy.scan,
            ),
          ),
        if (partsPartlyRead.isNotEmpty)
          FieldWarning(partsPartlyReadText(partsPartlyRead)),
        if (unplaced.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s),
          Text(unplacedText, style: theme.bodyText),
          for (final words in unplaced)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpace.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(otherWords(words), style: theme.textTheme.titleMedium),
                    Text(unplacedPart(words), style: theme.secondaryText),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  /// What is on the form that the app has no field for, so nothing the
  /// person wrote is left out unsaid.
  Widget _alsoWritten(ThemeData theme) => SectionCard(
    margin: const EdgeInsets.only(top: AppSpace.betweenCards),
    children: [
      MoreDetails(
        open: _alsoOpen,
        onToggle: () => setState(() => _alsoOpen = !_alsoOpen),
        label: '$alsoWrittenHeading (${widget.reading.alsoWritten.length})',
        toggleKey: const ValueKey('also-written'),
        fieldsKey: const ValueKey('also-written-list'),
        children: [
          Text(alsoWrittenText, style: theme.secondaryText),
          for (final words in widget.reading.alsoWritten)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s),
              child: Text(otherWords(words), style: theme.textTheme.bodyMedium),
            ),
        ],
      ),
    ],
  );

  Widget _valueRow(ValueOffer offer, PlanUse use) {
    final read = offer.read;
    final label = planFieldLabel(read.target);
    final value = switch (read.target) {
      PlanField.propertyTotalAcres when read.value != null => formatNumber(
        double.parse(read.value!),
      ),
      _ => read.shown,
    };
    return _Row(
      key: _rows.putIfAbsent(read, GlobalKey.new),
      title: read.target == PlanField.planActivities && value != null
          ? value
          : '$label: ${value ?? enterItYourself}',
      lines: [writtenOnForm(_form, read.field, read.asWritten), ?read.why],
      note: offer.note,
      problem: use.problems[read],
      state: offer.state,
      value: _choices.values.contains(read),
      onChanged: (tick) => setState(
        () => tick ? _choices.values.add(read) : _choices.values.remove(read),
      ),
    );
  }

  Widget _practiceRow(PracticeOffer offer, PlanUse use) {
    final read = offer.read;
    final only = read.catalogKey;
    final picked = _choices.practices[read] ?? only;
    // Whether the practice will be, or already is, in the draft.
    final chosen =
        _choices.practices.containsKey(read) ||
        (only != null && offer.isHeld(only));
    final items = [for (final item in read.items) '"${titleOnForm(item)}"']
        .join(', ');
    final lines = [
      'On your plan: $items (Part VIII).',
      ?read.why,
      for (final words in read.words) otherWords(words),
    ];
    final problem = use.problems[read];
    return Column(
      key: _rows.putIfAbsent(read, GlobalKey.new),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (only != null)
          _Row(
            title: _nameOf(only),
            lines: lines,
            note: offer.isHeld(only) ? OfferNotes.same : null,
            problem: problem,
            state: offer.isHeld(only) ? OfferState.same : OfferState.fills,
            value: chosen,
            onChanged: (tick) => setState(
              () => tick
                  ? _choices.practices[read] = only
                  : _choices.practices.remove(read),
            ),
          )
        else
          _choice(offer, lines, problem),
        if (read.amount case final amount?)
          _amountRow(offer, amount, chosen ? picked! : null, use),
      ],
    );
  }

  String _nameOf(String key) => widget.catalog.byKey(key)!.name;

  /// A practice the form's wording leaves open: nothing is used until one
  /// is picked.
  Widget _choice(PracticeOffer offer, List<String> lines, String? problem) {
    final read = offer.read;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Which practice is this?',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          _Lines(lines: lines, problem: problem),
          RadioGroup<String>(
            groupValue: _none.contains(read) ? '' : _choices.practices[read],
            onChanged: (key) => setState(() {
              if (key == null || key.isEmpty) {
                _none.add(read);
                _choices.practices.remove(read);
              } else {
                _none.remove(read);
                _choices.practices[read] = key;
              }
            }),
            child: Column(
              children: [
                for (final key in read.choices)
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: key,
                    title: Text(_nameOf(key)),
                    subtitle: offer.isHeld(key)
                        ? const Text(OfferNotes.same)
                        : null,
                  ),
                const RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: '',
                  title: Text(noneOfTheseLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The practice's target, with a tick of its own. [key] is the practice
  /// it is for, or null while the practice isn't chosen.
  Widget _amountRow(
    PracticeOffer offer,
    ReadAmount amount,
    String? key,
    PlanUse use,
  ) {
    final read = offer.read;
    final state = key == null
        ? amount.value == null
              ? OfferState.words
              : OfferState.fills
        : offer.amountState(key);
    String target(double? value, PracticeUnit unit) => targetLabel(
      value,
      unit,
      countWord: widget.catalog.countWordOf(key ?? read.choices.first),
    );
    final copies = key == null ? const <HeldPractice>[] : offer.heldAs(key);
    final note = switch (state) {
      OfferState.same => OfferNotes.same,
      OfferState.adds => 'You have this practice with no target.',
      OfferState.replaces => OfferNotes.replaces(
        target(copies.single.targetAmount, copies.single.unit),
      ),
      OfferState.words when copies.length > 1 => OfferNotes.heldTwice,
      _ => null,
    };
    final warning = acresOverTotalWarning(
      amount.value == null ? '' : formatNumber(amount.value!),
      inAcres: amount.unit == PracticeUnit.acres,
      totalAcres: use.after.totalAcres,
    );
    final value = amount.value;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpace.xl),
      child: _Row(
        title:
            'Target: '
            '${value == null ? enterItYourself : target(value, amount.unit)}',
        lines: [
          for (final words in amount.written)
            if (words.field case final field?)
              writtenOnForm(_form, field, words.text),
          ?amount.why,
        ],
        note: note,
        warning: warning,
        state: state,
        value: key != null && _choices.amounts.contains(read),
        onChanged: key == null
            ? null
            : (tick) => setState(
                () => tick
                    ? _choices.amounts.add(read)
                    : _choices.amounts.remove(read),
              ),
      ),
    );
  }
}

/// One value: a tick, the value, and under it the plan's words, why it
/// didn't start ticked and what is entered now. A value that can't be used,
/// or is entered already, has an icon in the tick's place.
class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.title,
    required this.lines,
    required this.state,
    required this.value,
    required this.onChanged,
    this.note,
    this.problem,
    this.warning,
  });

  final String title;
  final List<String> lines;
  final String? note;
  final String? problem;
  final String? warning;
  final OfferState state;
  final bool value;

  /// Null while it can't be ticked yet.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final text = _Lines(
      lines: lines,
      note: note,
      problem: problem,
      warning: warning,
    );
    final onChanged = this.onChanged;
    return switch (state) {
      OfferState.same || OfferState.words => ListTile(
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: AppSpace.s,
        leading: SizedBox.square(
          dimension: AppSpace.minTarget,
          child: Icon(
            state == OfferState.same ? Icons.done_all : Icons.edit_outlined,
          ),
        ),
        title: Text(title),
        subtitle: text,
      ),
      _ => CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: AppSpace.s,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(title),
        subtitle: text,
        value: value,
        onChanged: onChanged == null ? null : (tick) => onChanged(tick!),
      ),
    };
  }
}

class _Lines extends StatelessWidget {
  const _Lines({required this.lines, this.note, this.problem, this.warning});

  final List<String> lines;
  final String? note;
  final String? problem;
  final String? warning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines) Text(line),
        if (note case final note?)
          Text(note, style: const TextStyle(fontWeight: FontWeight.w600)),
        if (warning case final warning?) FieldWarning(warning),
        if (problem case final problem?)
          Semantics(
            liveRegion: true,
            child: Text(
              problem,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
      ],
    );
  }
}
