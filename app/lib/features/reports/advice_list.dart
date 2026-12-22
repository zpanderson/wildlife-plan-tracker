import 'package:material_ui/material_ui.dart';

import '../../core/domain/advice.dart';
import '../../core/widgets/advice_view.dart';

/// "Before you build" (S06-8 AC1; design 6.1, 6.10; NFR-15): the year's
/// advice, one item after another, each with its source ("Source: …"), or
/// "Recommendation" and what it is based on, or the note alone
/// (`AdviceView`). It never disables anything: nothing on the screen reads
/// it but this list.
///
/// An item in [actions] has a button under it that leads to what it is
/// about ("Add details", S10-6).
class ReportAdviceList extends StatelessWidget {
  const ReportAdviceList({
    super.key,
    required this.advice,
    this.actions = const {},
  });

  final List<Advice> advice;
  final Map<Advice, ({String label, VoidCallback onPressed})> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('report-advice'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, item) in advice.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdviceView(
                  item,
                  key: ValueKey('report-advice-$index'),
                  textKey: ValueKey('report-advice-text-$index'),
                ),
                if (actions[item] case final action?)
                  Padding(
                    // Under the advice's text, after its icon.
                    padding: const EdgeInsets.only(left: 26, top: 4),
                    child: OutlinedButton(
                      key: ValueKey('report-advice-action-$index'),
                      onPressed: action.onPressed,
                      child: Text(action.label),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
