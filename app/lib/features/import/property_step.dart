import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/today.dart';
import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/plan_import_service.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/property_repository.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/number_input.dart';
import '../../core/domain/plan_input.dart';
import '../../core/domain/plan_reading/plan_form.dart' show PlanField;
import '../../core/domain/plan_reading/plan_reading_texts.dart';
import '../../core/domain/plan_reading/plan_says.dart';
import '../../core/domain/property_input.dart';
import '../../core/domain/text_input.dart';
import '../../core/widgets/acreage_notice.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/county_field.dart';
import '../../core/widgets/district_section.dart';
import '../../core/widgets/ecoregion_field.dart';
import '../../core/widgets/form_validation.dart';
import 'boundary_section.dart';
import 'wizard_layout.dart';

/// Shown when saving the step fails (S03-31 AC13).
const propertyStepSaveFailedMessage = "This step couldn't be saved. Try again.";

/// The [PropertyFields] fields the step doesn't show as fields: the name
/// (only as the heading), and S03-29's additional counties, physical
/// address, Location, Legal description and High fence note. A stored
/// value of theirs that breaks a rule is shown as advice and kept (S03-31
/// AC10, AC11; S03-29 AC3). Owners and account numbers are no longer
/// property fields (S03-29 AC3), so the step shows nothing for them.
const propertyStepHiddenFields = {
  'name',
  'additionalCounties',
  'addressStreet',
  'addressCity',
  'addressState',
  'addressZip',
  // S04-2: the address's point, kept with the address.
  'addressPoint',
  'locationDescription',
  'legalDescription',
  'highFenceNote',
};

/// Step 2: the property's location and acreage and the plan's years,
/// target species and preparer (S01-8 AC14–AC16).
class PropertyStep extends ConsumerStatefulWidget {
  const PropertyStep({
    super.key,
    required this.draft,
    required this.property,
    this.says = const PlanSays([]),
    required this.onBack,
    required this.onNext,
  });

  final PlanVersion draft;
  final Property property;

  /// What the attached plan says: a field that is still that says "From
  /// your plan" (S14-4).
  final PlanSays says;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  ConsumerState<PropertyStep> createState() => _PropertyStepState();
}

class _PropertyStepState extends ConsumerState<PropertyStep> {
  final _formKey = GlobalKey<FormState>();

  /// County, district and ecoregion (S02-6).
  late var _location = widget.property.location;

  /// Whether Sprint 1's ecoregion text was matched to the list yet.
  var _ecoregionMatched = false;
  late final _totalAcres = TextEditingController(
    text: _numberText(widget.property.totalAcres),
  );
  late final _wildlifeAcres = TextEditingController(
    text: _numberText(widget.property.wildlifeAcres),
  );
  late final _startYear = TextEditingController(
    text: widget.draft.startYear?.toString(),
  );
  late final _endYear = TextEditingController(
    text: widget.draft.endYear?.toString(),
  );
  late final _targetSpecies = TextEditingController(
    text: widget.draft.targetSpecies.join(', '),
  );
  late final _preparer = TextEditingController(text: widget.draft.preparer);

  /// "I prepared this plan myself" (S02-9). The typed preparer is kept while
  /// it is ticked, so unticking brings it back.
  late var _preparedByOwner = widget.draft.preparedByOwner;
  late var _ongoing = widget.draft.endYear == null;

  /// Fields checked again when another changes (S02-7 AC6, S02-8).
  final _totalKey = GlobalKey<FormFieldState<String>>();
  final _wildlifeKey = GlobalKey<FormFieldState<String>>();
  final _endYearKey = GlobalKey<FormFieldState<String>>();
  var _saving = false;

  static String _numberText(double? value) =>
      value == null ? '' : formatNumber(value);

  @override
  void dispose() {
    for (final controller in [
      _totalAcres,
      _wildlifeAcres,
      _startYear,
      _endYear,
      _targetSpecies,
      _preparer,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  DateTime get _today => ref.read(todayProvider);

  /// The start year when it is valid, for checking the end year.
  int? get _validStartYear =>
      planStartYearError(_startYear.text, today: _today) == null
      ? int.parse(_startYear.text.trim())
      : null;

  Future<void> _next() async {
    if (_saving) return;
    // Every error shows, and the first is brought into view (S02-7 AC7).
    if (!await validateAndReveal(_formKey.currentState!)) return;
    if (!mounted) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(planImportServiceProvider)
          .savePropertyStep(
            widget.draft.id,
            PropertyStepValues(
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
              startYear: int.parse(_startYear.text.trim()),
              endYear: _ongoing ? null : int.parse(_endYear.text.trim()),
              targetSpecies: cleanSpecies(_targetSpecies.text),
              preparer: trimToNull(_preparer.text),
              preparedByOwner: _preparedByOwner,
            ),
          );
      widget.onNext();
    } catch (_) {
      // Next never stops with no message (S03-31 AC13); the step keeps
      // what was typed and Next can be tapped again.
      messenger.showSnackBar(
        const SnackBar(content: Text(propertyStepSaveFailedMessage)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ecoregions = ref.watch(ecoregionDataProvider).value;
    if (ecoregions != null && !_ecoregionMatched) {
      _ecoregionMatched = true;
      _location = _location.matchEcoregionText(ecoregions);
    }
    final headingStyle = Theme.of(context).textTheme.titleMedium;
    return Form(
      key: _formKey,
      child: WizardStepBody(
        content: [
          Text(widget.property.name, style: headingStyle),
          const SizedBox(height: 16),
          for (final problem in _storedProblems) ...[
            AdviceView(
              storedValueAdvice(problem.label, problem.message),
              key: ValueKey('stored-value-${problem.field}'),
              placement: AdvicePlacement.banner,
            ),
            const SizedBox(height: 16),
          ],
          CountyField(
            location: _location,
            onChanged: (value) => setState(() => _location = value),
            note: _mark(
              _says.value(PlanField.propertyCounty, _location.countyFips),
            ),
          ),
          DistrictSection(location: _location),
          _field(
            _totalAcres,
            'Total acres',
            fieldKey: _totalKey,
            validator: (text) => acreageErrors(
              totalAcres: text,
              wildlifeAcres: _wildlifeAcres.text,
            ).total,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _wildlifeKey.currentState?.validate(),
            fromPlan: (text) => _says.number(
              PlanField.propertyTotalAcres,
              readPositiveNumber(text).value,
            ),
          ),
          _field(
            _wildlifeAcres,
            'Wildlife acres',
            fieldKey: _wildlifeKey,
            validator: (text) => acreageErrors(
              totalAcres: _totalAcres.text,
              wildlifeAcres: text,
            ).wildlife,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            // The minimum acreage note follows the typing (S02-8 AC6).
            helperWidget: acreageNoticeFor(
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
            onChanged: (value) => setState(() => _location = value),
            note: _mark(
              _says.value(PlanField.propertyEcoregion, _location.ecoregionKey),
            ),
          ),
          const SizedBox(height: 8),
          BoundarySection(
            property: widget.property,
            totalAcres: _totalAcres,
            wildlifeAcres: _wildlifeAcres,
            onUse: (acres) {
              _totalAcres.text = acres;
              // As typing it does.
              _wildlifeKey.currentState?.validate();
            },
          ),
          const SizedBox(height: 24),
          Text('Plan', style: headingStyle),
          const SizedBox(height: 16),
          _field(
            _startYear,
            'Plan start year',
            validator: (text) => planStartYearError(text, today: _today),
            keyboard: TextInputType.number,
            // The end year follows the start year once the user has
            // reached it (S02-7 AC6, D02-6).
            onChanged: (_) => revalidateDependent(_endYearKey.currentState),
            fromPlan: (text) => _says.value(PlanField.planStartYear, text),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ongoing plan'),
            value: _ongoing,
            onChanged: _setOngoing,
          ),
          const SizedBox(height: 8),
          if (!_ongoing)
            _field(
              _endYear,
              'Plan end year',
              fieldKey: _endYearKey,
              validator: (text) =>
                  planEndYearError(text, startYear: _validStartYear),
              keyboard: TextInputType.number,
              fromPlan: (text) => _says.value(PlanField.planEndYear, text),
            ),
          _field(
            _targetSpecies,
            'Target species',
            helper: 'Separate with commas',
            validator: targetSpeciesError,
            fromPlan: (text) =>
                _says.list(PlanField.planTargetSpecies, cleanSpecies(text)),
          ),
          if (_preparedByOwner)
            _ownersAsPreparer()
          else
            _field(
              _preparer,
              'Prepared by',
              words: true,
              validator: preparerError,
              fromPlan: (text) => _says.value(PlanField.planPreparer, text),
            ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('I prepared this plan myself'),
            value: _preparedByOwner,
            onChanged: (value) =>
                setState(() => _preparedByOwner = value ?? false),
          ),
          const SizedBox(height: 8),
        ],
        actions: stepActions(
          onBack: widget.onBack,
          primary: 'Next',
          onPrimary: _saving ? null : _next,
        ),
      ),
    );
  }

  PlanSays get _says => widget.says;

  static String? _mark(bool fromPlan) => fromPlan ? fromYourPlanLabel : null;

  /// The property's stored values that break a blocking rule, in fields the
  /// step doesn't show (S03-31 AC11). The step saves without them, and the
  /// property keeps them.
  List<PropertyProblem> get _storedProblems => [
    for (final problem in PropertyFields.of(widget.property).problems())
      if (propertyStepHiddenFields.contains(problem.field)) problem,
  ];

  /// "Prepared by" as the property's owners, read-only (S02-9 AC2).
  Widget _ownersAsPreparer() {
    final owners = widget.property.owners;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InputDecorator(
        key: const ValueKey('prepared-by-owners'),
        decoration: InputDecoration(
          labelText: 'Prepared by',
          border: const OutlineInputBorder(),
          helperText: owners.isEmpty ? noOwnersHelper : null,
          helperMaxLines: 3,
        ),
        child: Text(
          preparerLabel(preparedByOwner: true, owners: owners)!,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }

  /// "Ongoing plan" changed: a typed end year is checked again (S02-7
  /// AC6). An empty end year that appears is checked on Next or when typed
  /// into, like any other field.
  void _setOngoing(bool value) {
    setState(() => _ongoing = value);
    if (!value) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => revalidateDependent(_endYearKey.currentState),
      );
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? Function(String text)? validator,
    TextInputType keyboard = TextInputType.text,
    String? helper,
    bool words = false,
    GlobalKey<FormFieldState<String>>? fieldKey,
    ValueChanged<String>? onChanged,
    Widget? helperWidget,
    bool Function(String text)? fromPlan,
  }) {
    String? help(String text) {
      final parts = [?_mark(fromPlan?.call(text) ?? false), ?helper];
      return parts.isEmpty ? null : parts.join(' · ');
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      // "From your plan" goes as soon as the text differs (S14-4).
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => TextFormField(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          key: fieldKey,
          controller: controller,
          onChanged: onChanged,
          decoration: InputDecoration(
            labelText: label,
            helperText: helperWidget == null ? help(controller.text) : null,
            helper: helperWidget,
            helperMaxLines: 3,
            border: const OutlineInputBorder(),
            errorMaxLines: 3,
          ),
          validator: validator == null ? null : (text) => validator(text ?? ''),
          keyboardType: keyboard,
          textCapitalization: words
              ? TextCapitalization.words
              : TextCapitalization.none,
          textInputAction: TextInputAction.next,
        ),
      ),
    );
  }
}
