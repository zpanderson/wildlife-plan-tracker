import 'package:material_ui/material_ui.dart';

import '../../../core/domain/advice.dart';
import '../../../core/domain/census/census_advice.dart';
import '../../../core/domain/census/census_validation.dart';
import '../../../core/domain/census/count_texts.dart';
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/more_details.dart';

/// A count's weather (S07-8 AC5; design 6.1, 6.6): "Temperature (°F)",
/// "Wind (mph)", "Wind direction", "Cloud cover (%)" and "Weather notes",
/// each checked as typed ("Fields and their rules"). Temperature alone
/// takes a "-". Under the wind and the cloud cover, TPWD's advice over 20
/// mph and 50% (S07-8 AC6), which never blocks Save.
///
/// S08-5 (C5): all under a "Weather" row, closed until wanted
/// (remembered on the phone; open when the count has weather, and kept
/// open while a field has an error). Temperature, wind and cloud cover
/// share one row when it is wide enough for them, and stack when it
/// isn't (a narrow phone or large text); the direction is a row of
/// chips, its ten words (Q254) and a stored word this build doesn't
/// know.
class WeatherFields extends StatelessWidget {
  const WeatherFields({
    super.key,
    required this.temperature,
    required this.wind,
    required this.windDirection,
    required this.cloudCover,
    required this.weatherNotes,
  });

  final TextEditingController temperature;
  final TextEditingController wind;

  /// The stored word, or null: none.
  final ValueNotifier<String?> windDirection;
  final TextEditingController cloudCover;
  final TextEditingController weatherNotes;

  /// The fold's setting on the phone (`moreDetails.countWeather`).
  static const form = 'countWeather';

  /// The width, at 1x text, the three short fields need side by side.
  static const rowWidth = 330.0;

  static InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    errorMaxLines: 4,
    floatingLabelBehavior: FloatingLabelBehavior.always,
  );

  static const _gap = SizedBox(height: 16);

  bool get _hasValue =>
      [
        temperature,
        wind,
        cloudCover,
        weatherNotes,
      ].any((c) => c.text.trim().isNotEmpty) ||
      windDirection.value != null;

  bool get _hasError =>
      temperatureError(temperature.text) != null ||
      windError(wind.text) != null ||
      cloudCoverError(cloudCover.text) != null ||
      weatherNotesError(weatherNotes.text) != null;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      temperature,
      wind,
      cloudCover,
      weatherNotes,
      windDirection,
    ]),
    builder: (context, _) => RememberedMoreDetails(
      form: form,
      label: CountTexts.weather,
      openAtStart: _hasValue,
      forceOpen: _hasError,
      toggleKey: const ValueKey('count-weather-toggle'),
      fieldsKey: const ValueKey('count-weather'),
      children: [_fields(context)],
    ),
  );

  Widget _fields(BuildContext context) {
    final temperatureField = TextFormField(
      key: const ValueKey('count-temperature'),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: temperature,
      decoration: _decoration(CountTexts.temperature),
      // A keyboard with a minus key ("Fields and their rules").
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      validator: (text) => temperatureError(text ?? ''),
    );
    final windField = TextFormField(
      key: const ValueKey('count-wind'),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: wind,
      decoration: _decoration(CountTexts.wind),
      keyboardType: TextInputType.number,
      validator: (text) => windError(text ?? ''),
    );
    final cloudField = TextFormField(
      key: const ValueKey('count-cloud-cover'),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: cloudCover,
      decoration: _decoration(CountTexts.cloudCover),
      keyboardType: TextInputType.number,
      validator: (text) => cloudCoverError(text ?? ''),
    );
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < rowWidth * scale) {
              return Column(
                key: const ValueKey('count-weather-stacked'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [temperatureField, _gap, windField, _gap, cloudField],
              );
            }
            return Row(
              key: const ValueKey('count-weather-row'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: temperatureField),
                const SizedBox(width: 8),
                Expanded(child: windField),
                const SizedBox(width: 8),
                Expanded(child: cloudField),
              ],
            );
          },
        ),
        _Advice(
          controller: wind,
          advice: (text) => windError(text) == null
              ? countWindAdvice(readWholeNumber(text))
              : null,
          adviceKey: const ValueKey('count-wind-advice'),
        ),
        _Advice(
          controller: cloudCover,
          advice: (text) => cloudCoverError(text) == null
              ? countCloudAdvice(readWholeNumber(text))
              : null,
          adviceKey: const ValueKey('count-cloud-advice'),
        ),
        _gap,
        _DirectionChips(windDirection: windDirection),
        _gap,
        TextFormField(
          key: const ValueKey('count-weather-notes'),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          controller: weatherNotes,
          decoration: _decoration(CountTexts.weatherNotes),
          validator: (text) => weatherNotesError(text ?? ''),
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }
}

/// "Wind direction" as chips (S08-5, C5): one chosen at most; a tap on
/// the chosen one clears it ("None"). A stored word this build doesn't
/// know shows as its own chip, chosen, and stays (D16).
class _DirectionChips extends StatelessWidget {
  const _DirectionChips({required this.windDirection});

  final ValueNotifier<String?> windDirection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = windDirection.value;
    return Column(
      key: const ValueKey('count-wind-direction'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          CountTexts.windDirection,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final choice in [
              ...windDirectionWords,
              if (word != null && !windDirectionWords.contains(word)) word,
            ])
              ChoiceChip(
                key: ValueKey('count-wind-direction-$choice'),
                label: Text(windDirectionLabel(choice)),
                selected: word == choice,
                onSelected: (chosen) =>
                    windDirection.value = chosen ? choice : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// The advice [advice] gives for [controller]'s text, following what is
/// typed; nothing when there is none.
class _Advice extends StatelessWidget {
  const _Advice({
    required this.controller,
    required this.advice,
    required this.adviceKey,
  });

  final TextEditingController controller;
  final Advice? Function(String text) advice;
  final Key adviceKey;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final shown = advice(controller.text);
      if (shown == null) return const SizedBox.shrink();
      return Padding(
        key: adviceKey,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: AdviceView(shown),
      );
    },
  );
}
