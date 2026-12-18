import 'package:material_ui/material_ui.dart';

import '../../../core/domain/advice.dart';
import '../../../core/domain/census/census_advice.dart';
import '../../../core/domain/census/census_validation.dart';
import '../../../core/domain/census/count_texts.dart';
import '../../../core/widgets/advice_view.dart';

/// A count's weather (S07-8 AC5; design 6.1, 6.6): "Temperature (°F)",
/// "Wind (mph)", "Wind direction", "Cloud cover (%)" and "Weather notes",
/// each checked as typed ("Fields and their rules"). Temperature alone
/// takes a "-". Under the wind and the cloud cover, TPWD's advice over 20
/// mph and 50% (S07-8 AC6), which never blocks Save.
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

  static InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    errorMaxLines: 3,
  );

  static const _gap = SizedBox(height: 16);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: const ValueKey('count-weather'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(CountTexts.weather, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        TextFormField(
          key: const ValueKey('count-temperature'),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          controller: temperature,
          decoration: _decoration(CountTexts.temperature),
          // A keyboard with a minus key ("Fields and their rules").
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          validator: (text) => temperatureError(text ?? ''),
        ),
        _gap,
        _WithAdvice(
          controller: wind,
          advice: (text) => windError(text) == null
              ? countWindAdvice(readWholeNumber(text))
              : null,
          adviceKey: const ValueKey('count-wind-advice'),
          child: TextFormField(
            key: const ValueKey('count-wind'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: wind,
            decoration: _decoration(CountTexts.wind),
            keyboardType: TextInputType.number,
            validator: (text) => windError(text ?? ''),
          ),
        ),
        _gap,
        ValueListenableBuilder<String?>(
          valueListenable: windDirection,
          builder: (context, word, _) => DropdownButtonFormField<String?>(
            key: const ValueKey('count-wind-direction'),
            initialValue: word,
            decoration: _decoration(CountTexts.windDirection),
            isExpanded: true,
            items: [
              const DropdownMenuItem<String?>(
                child: Text(CountTexts.noWindDirection),
              ),
              for (final choice in windDirectionWords)
                DropdownMenuItem<String?>(
                  value: choice,
                  child: Text(windDirectionLabel(choice)),
                ),
              // A word this build doesn't know stays, shown as stored
              // (D16).
              if (word != null && !windDirectionWords.contains(word))
                DropdownMenuItem<String?>(
                  value: word,
                  child: Text(windDirectionLabel(word)),
                ),
            ],
            onChanged: (value) => windDirection.value = value,
          ),
        ),
        _gap,
        _WithAdvice(
          controller: cloudCover,
          advice: (text) => cloudCoverError(text) == null
              ? countCloudAdvice(readWholeNumber(text))
              : null,
          adviceKey: const ValueKey('count-cloud-advice'),
          child: TextFormField(
            key: const ValueKey('count-cloud-cover'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: cloudCover,
            decoration: _decoration(CountTexts.cloudCover),
            keyboardType: TextInputType.number,
            validator: (text) => cloudCoverError(text ?? ''),
          ),
        ),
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

/// [child], with the advice [advice] gives for [controller]'s text under
/// it, following what is typed.
class _WithAdvice extends StatelessWidget {
  const _WithAdvice({
    required this.controller,
    required this.advice,
    required this.adviceKey,
    required this.child,
  });

  final TextEditingController controller;
  final Advice? Function(String text) advice;
  final Key adviceKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, child) {
      final shown = advice(controller.text);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          child!,
          if (shown != null)
            Padding(
              key: adviceKey,
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: AdviceView(shown),
            ),
        ],
      );
    },
    child: child,
  );
}
