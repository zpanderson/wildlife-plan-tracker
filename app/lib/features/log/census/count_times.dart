import 'package:material_ui/material_ui.dart';

import '../../../core/domain/census/census_advice.dart' show countLengthAdvice;
import '../../../core/domain/census/count_texts.dart';
import '../../../core/domain/formatting.dart' show formatTimeOfDay;
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/asked.dart';

/// A count's "Start time" and "End time" (S07-8 AC4; design 6.6): each a
/// time of day chosen with the time picker, or empty. An end earlier than
/// the start is accepted, with "Ends after midnight" under it: the count
/// ended after midnight (O78). Under them, "This count ran 9 h 40 min.
/// Check the times." for a count over 6 hours (S07-8 AC6). Nothing here
/// blocks Save.
class CountTimes extends StatelessWidget {
  const CountTimes({super.key, required this.start, required this.end});

  /// Minutes after midnight (D2), or null: empty.
  final ValueNotifier<int?> start;
  final ValueNotifier<int?> end;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([start, end]),
    builder: (context, _) {
      final advice = countLengthAdvice(start.value, end.value);
      return Column(
        key: const ValueKey('count-times'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TimeField(
            key: const ValueKey('count-start-time'),
            label: CountTexts.startTime,
            clearLabel: CountTexts.clearStartTime,
            value: start,
          ),
          const SizedBox(height: 16),
          _TimeField(
            key: const ValueKey('count-end-time'),
            label: CountTexts.endTime,
            clearLabel: CountTexts.clearEndTime,
            value: end,
            helper: endsAfterMidnight(start.value, end.value)
                ? CountTexts.endsAfterMidnight
                : null,
            initial: start.value,
          ),
          if (advice != null)
            Padding(
              key: const ValueKey('count-length-advice'),
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: AdviceView(advice),
            ),
        ],
      );
    },
  );
}

/// One time of day: its label and "9:42 PM", or empty. Tapping it opens
/// the time picker; its clear button empties it.
class _TimeField extends StatefulWidget {
  const _TimeField({
    super.key,
    required this.label,
    required this.clearLabel,
    required this.value,
    this.helper,
    this.initial,
  });

  final String label;
  final String clearLabel;
  final ValueNotifier<int?> value;

  /// The line under the field, or null.
  final String? helper;

  /// The time the picker starts at when the field is empty, or null: now.
  final int? initial;

  @override
  State<_TimeField> createState() => _TimeFieldState();
}

class _TimeFieldState extends State<_TimeField> with SheetAsking<_TimeField> {
  Future<void> _pick() async {
    final asked = ask();
    final minutes = widget.value.value ?? widget.initial;
    final picked = await showTimePicker(
      context: context,
      initialTime: minutes == null
          ? TimeOfDay.now()
          : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      helpText: widget.label,
    );
    if (!asked.still || picked == null) return;
    widget.value.value = picked.hour * 60 + picked.minute;
  }

  @override
  Widget build(BuildContext context) {
    final minutes = widget.value.value;
    return InkWell(
      onTap: _pick,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        isEmpty: minutes == null,
        decoration: InputDecoration(
          labelText: widget.label,
          border: const OutlineInputBorder(),
          // Above the box, as on the rest of the form (QA Sprint 8
          // observation 4; L4).
          floatingLabelBehavior: FloatingLabelBehavior.always,
          helperText: widget.helper,
          helperMaxLines: 3,
          suffixIcon: minutes == null
              ? const Icon(Icons.schedule)
              : IconButton(
                  tooltip: widget.clearLabel,
                  icon: const Icon(Icons.clear),
                  onPressed: () => widget.value.value = null,
                ),
        ),
        child: Text(
          minutes == null ? '' : formatTimeOfDay(minutes),
          key: const ValueKey('count-time-text'),
        ),
      ),
    );
  }
}
