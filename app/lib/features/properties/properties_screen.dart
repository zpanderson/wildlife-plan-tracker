import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/backup.dart' show backupAndRestoreLabel;
import '../../core/app/current_property.dart';
import '../../core/data/database.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/about_texts.dart' show aboutLabel;
import '../../core/domain/property_input.dart';
import '../../core/widgets/add_property_prompt.dart';

/// Properties tab: every property by name; tapping one makes it current and
/// opens Home (S01-7 AC1, AC6, AC7).
class PropertiesScreen extends ConsumerWidget {
  const PropertiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final properties = ref.watch(propertiesProvider);
    final list = properties.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Properties'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (route) => context.push(route),
            itemBuilder: (_) => const [
              // S03-26 AC2.
              PopupMenuItem(
                value: AppRoutes.backup,
                child: Text(backupAndRestoreLabel),
              ),
              // S03-20 AC1.
              PopupMenuItem(value: AppRoutes.about, child: Text(aboutLabel)),
            ],
          ),
        ],
      ),
      floatingActionButton: list == null || list.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.newProperty),
              icon: const Icon(Icons.add),
              label: const Text('Add property'),
            ),
      body: switch (properties) {
        AsyncValue(hasValue: true, value: final List<Property> items) =>
          items.isEmpty
              ? const AddPropertyPrompt(message: 'No properties yet')
              : ListView.builder(
                  // Room for the FAB below the last row.
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: items.length,
                  itemBuilder: (context, index) =>
                      _PropertyRow(property: items[index]),
                ),
        AsyncValue(:final error?) => Center(
          child: Text("Your properties couldn't be loaded.\n$error"),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _PropertyRow extends ConsumerWidget {
  const _PropertyRow({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitle = propertySubtitle(
      county: property.county,
      totalAcres: property.totalAcres,
    );
    return ListTile(
      title: Text(property.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final router = GoRouter.of(context);
        // A map tool's "Keep editing" keeps the list where it is (D43,
        // S05-20 AC2).
        if (!await selectCurrentProperty(ref, property.id)) return;
        router.go(AppRoutes.home);
      },
    );
  }
}
