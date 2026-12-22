import 'package:material_ui/material_ui.dart';

import '../../core/domain/annual_report.dart';
import '../../core/domain/month_day.dart';
import '../../core/domain/report_requirement.dart';
import 'property_texts.dart';

/// The property form's "Annual report" section (S03-1 AC1 to AC3): "Report
/// required" and, unless the report isn't required, "Due date" as a month,
/// a day and "Clear", with the county list's suggestion under it when it
/// has one. The form holds the values.
class AnnualReportFields extends StatelessWidget {
  const AnnualReportFields({
    super.key,
    this.showHeading = true,
    required this.required,
    required this.month,
    required this.day,
    required this.suggestion,
    required this.onRequiredChanged,
    required this.onDueChanged,
  });

  /// Whether it shows its own heading; not inside a card that has it
  /// (S09-4, the property form's folds).
  final bool showHeading;

  final ReportRequirement required;
  final int? month;
  final int? day;

  /// The county list's suggested due date, or null (S03-1 AC3).
  final MonthDay? suggestion;
  final ValueChanged<ReportRequirement> onRequiredChanged;

  /// The month and day chosen, either of them null.
  final void Function(int? month, int? day) onDueChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errors = reportDueErrors(month: month, day: day);
    final suggestion = this.suggestion;
    return Padding(
      key: const ValueKey('annual-report-fields'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeading) ...[
            Semantics(
              header: true,
              child: Text(
                annualReportHeading,
                style: theme.textTheme.titleSmall,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(reportRequiredLabel, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 4),
          SegmentedButton<ReportRequirement>(
            key: const ValueKey('report-required'),
            segments: [
              for (final value in ReportRequirement.values)
                ButtonSegment(
                  value: value,
                  label: Text(reportRequiredSegmentLabel(value)),
                ),
            ],
            selected: {required},
            showSelectedIcon: false,
            onSelectionChanged: (selected) =>
                onRequiredChanged(selected.single),
          ),
          if (required != ReportRequirement.notRequired) ...[
            const SizedBox(height: 16),
            Text(dueDateLabel, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    // A new key when the value changes from outside the
                    // field ("Clear", "Use"), so it shows it.
                    key: ValueKey('report-due-month-$month'),
                    initialValue: month,
                    isExpanded: true,
                    autovalidateMode: AutovalidateMode.always,
                    validator: (_) => errors.month,
                    decoration: const InputDecoration(
                      labelText: dueMonthLabel,
                      border: OutlineInputBorder(),
                      errorMaxLines: 2,
                    ),
                    items: [
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem(
                          value: m,
                          child: Text(shortMonthName(m)),
                        ),
                    ],
                    onChanged: (m) => onDueChanged(m, dayForMonth(day, m)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('report-due-day-$month-$day'),
                    initialValue: day,
                    isExpanded: true,
                    autovalidateMode: AutovalidateMode.always,
                    validator: (_) => errors.day,
                    decoration: const InputDecoration(
                      labelText: dueDayLabel,
                      border: OutlineInputBorder(),
                      errorMaxLines: 2,
                    ),
                    items: [
                      for (final d in daysOfMonth(month))
                        DropdownMenuItem(value: d, child: Text('$d')),
                    ],
                    onChanged: (d) => onDueChanged(month, d),
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: TextButton(
                    onPressed: () => onDueChanged(null, null),
                    child: const Text(clearDueDateLabel),
                  ),
                ),
              ],
            ),
            if (suggestion != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        suggestedReportDueLine(suggestion),
                        key: const ValueKey('report-due-suggestion'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          onDueChanged(suggestion.month, suggestion.day),
                      child: const Text(useSuggestionLabel),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
