import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/import_steps.dart';
import '../../core/catalog/catalog.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/practice_input.dart';
import '../../core/widgets/learn_more.dart';
import 'wizard_draft.dart';

/// The catalog practices of one activity, in catalog order (S01-9 AC2,
/// AC10). Picking one opens the practice editor prefilled from it; a
/// practice with TPWD links has a "Learn more" button (S02-4 AC1).
class CatalogPickerScreen extends ConsumerWidget {
  const CatalogPickerScreen({
    super.key,
    required this.propertyId,
    required this.activity,
    this.mode = WizardMode.importPlan,
  });

  final String propertyId;
  final Activity activity;

  /// The wizard whose draft the practice is added to (S02-13).
  final WizardMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final draft = ref.watch(wizardDraftProvider(mode, propertyId)).value;
    final practices = draft == null
        ? null
        : ref.watch(practicesProvider(draft.id)).value;
    final added = {
      for (final practice in practices ?? const <PlannedPractice>[])
        ?practice.catalogKey,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Add from catalog')),
      body: switch (catalog) {
        AsyncValue(hasValue: true, value: final loaded?) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Semantics(
                header: true,
                child: Text(
                  activity.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            for (final entry in loaded.forActivity(activity))
              ListTile(
                title: Text(entry.name),
                subtitle: Text(
                  catalogPracticeSummary(
                    unit: entry.defaultUnit,
                    window: entry.defaultWindow,
                    frequency: entry.defaultFrequency,
                    countWord: entry.countWord,
                  ),
                ),
                trailing: _trailing(
                  added: added.contains(entry.key),
                  practice: entry,
                ),
                onTap: () => context.pushReplacement(
                  AppRoutes.newPractice(
                    propertyId,
                    activity,
                    catalogKey: entry.key,
                    mode: mode,
                  ),
                ),
              ),
          ],
        ),
        AsyncValue(:final error?) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text("The practice catalog couldn't be loaded.\n$error"),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// "Added" and the "Learn more" button, whichever apply.
Widget? _trailing({required bool added, required CatalogPractice practice}) {
  final hasLinks = practice.references.isNotEmpty;
  if (!added && !hasLinks) return null;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (added) const _AddedLabel(),
      if (hasLinks) LearnMoreButton(practice: practice),
    ],
  );
}

/// "Added", beside a catalog practice already in the plan. It can still be
/// added again, e.g. for a second pasture.
class _AddedLabel extends StatelessWidget {
  const _AddedLabel();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check, size: 18, color: color),
        const SizedBox(width: 4),
        Text('Added', style: TextStyle(color: color)),
      ],
    );
  }
}
