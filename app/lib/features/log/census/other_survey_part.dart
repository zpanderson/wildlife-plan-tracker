import 'package:material_ui/material_ui.dart';

import '../../../core/data/census_service.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_records.dart';
import '../../../core/domain/census/census_texts.dart';
import '../../../core/domain/census/census_validation.dart';
import '../../../core/domain/text_input.dart' show maxLengthError;
import '../../../core/widgets/form_session.dart' show FormInput;
import 'census_part.dart';
import 'counts_table.dart';

/// "Other survey" (S07-7 AC5; CEN-1's custom survey; design 6.1): a
/// "Survey name" and the counts table. The name is proposed once, from the
/// planned practice's description (empty for unplanned work), and is
/// required. Saved as a `census_surveys` row of method `custom`, or, on
/// "Edit entry", of the method it has (a method this build doesn't know
/// reads as another survey, design 6.2).
class OtherSurveyPart extends CensusPart {
  OtherSurveyPart(CensusPartSetup setup)
    : propertyId = setup.propertyId,
      _saved = setup.survey,
      _table = CountsTableController(
        opened: setup.survey == null ? null : setup.totals,
      ) {
    final saved = setup.survey;
    _name.text = saved != null
        ? saved.methodName ?? ''
        : setup.plannedDescription ?? '';
    _table.addListener(notifyListeners);
  }

  final String propertyId;
  final CensusSurveyInfo? _saved;
  final _name = TextEditingController();
  final CountsTableController _table;

  /// The stored method: `custom` for a new survey.
  String get _method => _saved?.method ?? CensusMethods.custom;

  @override
  CensusKind get kind => CensusKind.otherSurvey;

  @override
  Object get inputs => [_name, FormInput(_table.inputs)];

  @override
  SurveyFields? get openedDetail => switch (_saved) {
    null => null,
    final saved => SurveyFields(
      method: saved.method,
      methodName: saved.methodName,
      startMinute: saved.startMinute,
      endMinute: saved.endMinute,
      observedFrom: saved.observedFrom,
      temperatureF: saved.temperatureF,
      windMph: saved.windMph,
      windDirection: saved.windDirection,
      cloudCoverPct: saved.cloudCoverPct,
      weatherNotes: saved.weatherNotes,
    ),
  };

  @override
  SurveyFields detailNow() {
    final name = _name.text.trim();
    final opened = openedDetail;
    if (opened == null) {
      return SurveyFields(
        method: _method,
        methodName: name.isEmpty ? null : name,
      );
    }
    // Only the name is this part's; the other columns stay as opened, so
    // a Save writes none of them (D41).
    return SurveyFields(
      method: opened.method,
      methodName: name.isEmpty ? null : name,
      startMinute: opened.startMinute,
      endMinute: opened.endMinute,
      observedFrom: opened.observedFrom,
      temperatureF: opened.temperatureF,
      windMph: opened.windMph,
      windDirection: opened.windDirection,
      cloudCoverPct: opened.cloudCoverPct,
      weatherNotes: opened.weatherNotes,
    );
  }

  @override
  Map<CountKey, int> get openedCounts => _table.opened;

  @override
  Map<CountKey, int> countsNow() => _table.countsNow();

  /// "Survey name": required for a survey of method `custom`, and 100
  /// characters at most ("Fields and their rules").
  String? _nameError(String text) => _method == CensusMethods.custom
      ? surveyNameError(text)
      : maxLengthError(text, maxSurveyNameLength);

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('census-part-otherSurvey'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          key: const ValueKey('survey-name'),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          controller: _name,
          decoration: const InputDecoration(
            labelText: CensusTexts.surveyName,
            border: OutlineInputBorder(),
            errorMaxLines: 3,
          ),
          validator: (text) => _nameError(text ?? ''),
          textCapitalization: TextCapitalization.sentences,
        ),
      ),
      CountsTable(propertyId: propertyId, controller: _table),
    ],
  );

  @override
  void dispose() {
    _name.dispose();
    _table
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}
