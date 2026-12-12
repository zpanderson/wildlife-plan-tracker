import 'package:material_ui/material_ui.dart';

import '../../core/domain/advice.dart';
import '../../core/widgets/advice_view.dart';

/// "Before you build" (S06-8 AC1; design 6.1, 6.10; NFR-15): the year's
/// advice, one item after another, each with its source ("Source: …"), or
/// "Recommendation" and what it is based on, or the note alone
/// (`AdviceView`). It never disables anything: nothing on the screen reads
/// it but this list.
class ReportAdviceList extends StatelessWidget {
  const ReportAdviceList({super.key, required this.advice});

  final List<Advice> advice;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('report-advice'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, item) in advice.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AdviceView(
              item,
              key: ValueKey('report-advice-$index'),
              textKey: ValueKey('report-advice-text-$index'),
            ),
          ),
      ],
    );
  }
}
