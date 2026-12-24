import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/app/plan_reading_providers.dart';
import '../../core/domain/plan_reading/plan_reading_texts.dart';
import '../../core/reading/plan_reader.dart';

/// "What the app can read" on the Attach step (S14-4; O95): what reading is
/// useful for, always in view, and on a tap what it fills in, what is left
/// to enter and how well each kind of file works.
class ReadingCard extends ConsumerStatefulWidget {
  const ReadingCard({super.key});

  @override
  ConsumerState<ReadingCard> createState() => _ReadingCardState();
}

class _ReadingCardState extends ConsumerState<ReadingCard> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readers = ref.watch(planReadersProvider);
    bool reads(String name) => readers.any(
      (reader) => reader.reads(PlanSourceFile(name: name, path: '')),
    );
    return Card(
      key: const ValueKey('reading-card'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      semanticContainer: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: _open,
            child: ListTile(
              key: const ValueKey('reading-card-toggle'),
              title: Text(readingCardTitle, style: theme.sectionText),
              subtitle: const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpace.xs),
                child: Text(readingCardText),
              ),
              trailing: Icon(_open ? Icons.expand_less : Icons.expand_more),
              onTap: () => setState(() => _open = !_open),
            ),
          ),
          if (_open)
            Padding(
              key: const ValueKey('reading-card-more'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ..._part(theme, readingFillsHeading, readingFillsText),
                  ..._part(theme, readingEnterHeading, readingEnterText),
                  Text(readingKindsHeading, style: theme.textTheme.titleSmall),
                  for (final kind in readingKinds(
                    readsPdf: reads('plan.pdf'),
                    readsScan: reads('page.jpg'),
                  ))
                    MergeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(kind.file, style: theme.textTheme.labelLarge),
                            Text(kind.line, style: theme.secondaryText),
                            if (kind.note case final note?)
                              Text(note, style: theme.secondaryText),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _part(ThemeData theme, String heading, String text) => [
    Text(heading, style: theme.textTheme.titleSmall),
    const SizedBox(height: AppSpace.xs),
    Text(text, style: theme.textTheme.bodyMedium),
    const SizedBox(height: AppSpace.m),
  ];
}
