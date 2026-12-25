import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/practice_place_names.dart';
import '../../core/app/app_routes.dart';
import '../../core/app/current_property.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/dashboard.dart';
import '../../core/domain/entry_list.dart';
import '../../core/domain/map/place_uses.dart' show practiceWhere;
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_progress.dart';
import '../../core/widgets/system_bar.dart';
import '../../core/domain/plan_labels.dart' show unplannedWorkLabel;

/// A practice's line on "Pick a practice" (S09-8, L5): "30 of 40 acres",
/// else "Done" or its entry count ("2 entries", "No entries").
String pickProgressLabel(PracticeProgress progress) =>
    progress.progressLabel ??
    (progress.status == PracticeStatus.done
        ? PracticeStatus.done.label
        : progress.entryCountLabel);

/// Opens [location] (the next step of "Log work") and, when it saved an
/// entry, closes this screen too, reporting the save to the screen below.
Future<void> openLogStep(BuildContext context, String location) async {
  final saved = await context.push<bool>(location);
  if (saved == true && context.mounted) context.pop(true);
}

/// "Pick a practice" (S01-11 AC2): "Recent", then the practices that apply
/// in the shown year by activity, then "Unplanned work". Picking a
/// practice opens the "Log work" form for it.
///
/// With [mapFeatureId] ("Log work here", S03-10 AC7), the form it leads to
/// has "Location on map" set to that feature.
class PickPracticeScreen extends ConsumerWidget {
  const PickPracticeScreen({super.key, this.mapFeatureId});

  final String? mapFeatureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propertyId = ref.watch(currentPropertyIdProvider);
    final year = ref.watch(shownYearProvider);
    if (propertyId == null) {
      return const _Scaffold(body: _Centered(Text('Add a property first.')));
    }
    final yearPlan = ref.watch(
      yearPlanProvider((propertyId: propertyId, year: year)),
    );
    final recentKeys = ref.watch(recentPracticeKeysProvider(propertyId));
    if (yearPlan.hasError || recentKeys.hasError) {
      return const _Scaffold(
        body: _Centered(Text("Your plan couldn't be loaded.")),
      );
    }
    if (!yearPlan.hasValue || !recentKeys.hasValue) {
      return const _Scaffold(body: _Centered(CircularProgressIndicator()));
    }
    final practices = yearPlan.requireValue.plan?.practices ?? const [];
    final recent = recentPractices(recentKeys.requireValue, practices);
    // Each row's progress in the year (S09-8, L5); none while it loads.
    final dashboard = ref
        .watch(yearDashboardProvider((propertyId: propertyId, year: year)))
        .value;
    String? progressOf(PlannedPracticeInfo practice) =>
        switch (dashboard?.progressOf(practice.practiceKey)) {
          final progress? => pickProgressLabel(progress),
          null => null,
        };
    final placeNames = ref.watch(practicePlaceNamesProvider(propertyId));
    // Its progress, then where it is done (S09-8, L5; S15-11).
    String? lineOf(PlannedPracticeInfo practice) {
      final parts = [
        ?progressOf(practice),
        ?practiceWhere(
          placeNames[practice.practiceKey] ?? const [],
          practice.location,
        ),
      ];
      return parts.isEmpty ? null : parts.join(' · ');
    }

    return _Scaffold(
      body: ListView(
        padding: padAboveSystemBar(context, const EdgeInsets.only(bottom: 24)),
        children: [
          if (recent.isNotEmpty)
            _Section(
              key: const ValueKey('pick-recent'),
              title: 'Recent',
              practices: recent,
              lineOf: lineOf,
              mapFeatureId: mapFeatureId,
            ),
          for (final group in groupByActivity(practices, (p) => p.activity))
            _Section(
              key: ValueKey('pick-${group.activity.name}'),
              title: group.activity.label,
              practices: group.items,
              lineOf: lineOf,
              mapFeatureId: mapFeatureId,
            ),
          const Divider(),
          ListTile(
            key: const ValueKey('pick-unplanned'),
            leading: const Icon(Icons.add_task),
            title: const Text(unplannedWorkLabel),
            subtitle: const Text('Pick the activity it was for'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openLogStep(
              context,
              mapFeatureId == null
                  ? AppRoutes.logUnplanned
                  : AppRoutes.logUnplannedAt(mapFeatureId),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    required this.practices,
    required this.lineOf,
    this.mapFeatureId,
  });

  final String title;
  final List<PlannedPracticeInfo> practices;

  /// The line under a row ("30 of 40 acres · North plot"), or null.
  final String? Function(PlannedPracticeInfo practice) lineOf;
  final String? mapFeatureId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        for (final practice in practices)
          ListTile(
            title: Text(practice.description),
            subtitle: switch (lineOf(practice)) {
              final line? => Text(line),
              null => null,
            },
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openLogStep(
              context,
              AppRoutes.logPractice(
                practice.practiceKey,
                mapFeatureId: mapFeatureId,
              ),
            ),
          ),
      ],
    );
  }
}

class _Scaffold extends StatelessWidget {
  const _Scaffold({required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pick a practice')),
      body: body,
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: child),
  );
}
