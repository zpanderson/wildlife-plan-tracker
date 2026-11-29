import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/data/watch_providers.dart';
import 'current_property.dart';

/// Opens the "Switch property" sheet (S01-7 AC8).
Future<void> showPropertySwitcher(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const PropertySwitcherSheet(),
    );

/// Every property, with a check on the current one, and an "Add property"
/// row. Tapping a property makes it current.
class PropertySwitcherSheet extends ConsumerWidget {
  const PropertySwitcherSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final properties = ref.watch(propertiesProvider).value ?? const [];
    final currentId = ref.watch(currentPropertyIdProvider);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Switch property',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final property in properties)
                    ListTile(
                      title: Text(
                        property.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: property.id == currentId
                          ? const Icon(
                              Icons.check,
                              semanticLabel: 'Current property',
                            )
                          : null,
                      onTap: () async {
                        final navigator = Navigator.of(context);
                        await selectCurrentProperty(ref, property.id);
                        navigator.pop();
                      },
                    ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: const Text('Add property'),
                    onTap: () {
                      final router = GoRouter.of(context);
                      Navigator.of(context).pop();
                      router.push(AppRoutes.newProperty);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
