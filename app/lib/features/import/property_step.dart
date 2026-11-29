import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalog/ecoregion_data_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/plan_import_service.dart';
import '../../core/data/providers.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/number_input.dart';
import '../../core/domain/plan_input.dart';
import '../../core/domain/property_input.dart';
import '../../core/domain/text_input.dart';
import '../properties/county_field.dart';
import '../properties/district_section.dart';
import '../properties/ecoregion_field.dart';
import 'wizard_layout.dart';

/// Step 2: the property's location and acreage and the plan's years,
/// target species and preparer (S01-8 AC14–AC16).
class PropertyStep extends ConsumerStatefulWidget {
  const PropertyStep({
    super.key,
    required this.draft,
    required this.property,
    required this.onBack,
    required this.onNext,
  });

  final PlanVersion draft;
  final Property property;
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
  late var _ongoing = widget.draft.endYear == null;
  var _submitted = false;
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

  DateTime get _today => ref.read(clockProvider)().toLocal();

  /// The start year when it is valid, for checking the end year.
  int? get _validStartYear =>
      planStartYearError(_startYear.text, today: _today) == null
      ? int.parse(_startYear.text.trim())
      : null;

  Future<void> _next() async {
    if (_saving) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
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
              targetSpecies: splitCommaList(_targetSpecies.text),
              preparer: trimToNull(_preparer.text),
            ),
          );
      widget.onNext();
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
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: WizardStepBody(
        content: [
          Text(widget.property.name, style: headingStyle),
          const SizedBox(height: 16),
          CountyField(
            location: _location,
            onChanged: (value) => setState(() => _location = value),
          ),
          DistrictSection(location: _location),
          _field(
            _totalAcres,
            'Total acres',
            validator: acresError,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          _field(
            _wildlifeAcres,
            'Wildlife acres',
            validator: (text) => wildlifeAcresError(
              totalAcres: _totalAcres.text,
              wildlifeAcres: text,
            ),
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          EcoregionField(
            location: _location,
            onChanged: (value) => setState(() => _location = value),
          ),
          const SizedBox(height: 8),
          Text('Plan', style: headingStyle),
          const SizedBox(height: 16),
          _field(
            _startYear,
            'Plan start year',
            validator: (text) => planStartYearError(text, today: _today),
            keyboard: TextInputType.number,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ongoing plan'),
            value: _ongoing,
            onChanged: (value) => setState(() => _ongoing = value),
          ),
          const SizedBox(height: 8),
          if (!_ongoing)
            _field(
              _endYear,
              'Plan end year',
              validator: (text) =>
                  planEndYearError(text, startYear: _validStartYear),
              keyboard: TextInputType.number,
            ),
          _field(
            _targetSpecies,
            'Target species',
            helper: 'Separate with commas',
          ),
          _field(_preparer, 'Prepared by', words: true),
        ],
        actions: stepActions(
          onBack: widget.onBack,
          primary: 'Next',
          onPrimary: _saving ? null : _next,
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? Function(String text)? validator,
    TextInputType keyboard = TextInputType.text,
    String? helper,
    bool words = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: const OutlineInputBorder(),
        ),
        validator: validator == null ? null : (text) => validator(text ?? ''),
        keyboardType: keyboard,
        textCapitalization: words
            ? TextCapitalization.words
            : TextCapitalization.none,
        textInputAction: TextInputAction.next,
      ),
    );
  }
}
