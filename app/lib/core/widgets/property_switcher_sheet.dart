import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_routes.dart';
import '../app/current_property.dart';
import '../app/map_overview.dart';
import '../data/watch_providers.dart';

/// The sheet's first row on the Map tab, and the Map tab's title while the
/// overview shows (S04-14 AC2, AC3; overview design, texts).
const allPropertiesLabel = 'All properties';

/// Opens the "Switch property" sheet (S01-7 AC8).
///
/// With [offerAllProperties] (the Map tab's title, S04-14 AC2), its first
/// row is "All properties" when there are two or more properties.
Future<void> showPropertySwitcher(
  BuildContext context, {
  bool offerAllProperties = false,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => PropertySwitcherSheet(offerAllProperties: offerAllProperties),
);

/// Every property, with a check on the current one, and an "Add property"
/// row. Tapping a property makes it current, which also ends the Map tab's
/// overview (D28).
///
/// With [offerAllProperties] and two or more properties, "All properties"
/// comes first: tapping it shows the Map tab's overview, and while the
/// overview shows, the sheet's one check is on it (S04-14 AC2, AC3).
class PropertySwitcherSheet extends ConsumerWidget {
  const PropertySwitcherSheet({super.key, this.offerAllProperties = false});

  /// Whether the sheet may offer "All properties" (only the Map tab's).
  final bool offerAllProperties;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final properties = ref.watch(propertiesProvider).value ?? const [];
    final currentId = ref.watch(currentPropertyIdProvider);
    final allProperties = offerAllProperties && properties.length >= 2;
    final overview = allProperties && ref.watch(mapOverviewProvider);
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
                  if (allProperties)
                    ListTile(
                      key: const ValueKey('switcher-all-properties'),
                      title: const Text(allPropertiesLabel),
                      trailing: overview
                          ? const Icon(
                              Icons.check,
                              semanticLabel: 'Shown on the map',
                            )
                          : null,
                      onTap: () {
                        ref.read(mapOverviewProvider.notifier).show();
                        Navigator.of(context).pop();
                      },
                    ),
                  for (final property in properties)
                    ListTile(
                      title: Text(
                        property.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: !overview && property.id == currentId
                          ? const Icon(
                              Icons.check,
                              semanticLabel: 'Current property',
                            )
                          : null,
                      onTap: () async {
                        // The sheet, taken before the wait: S05-20's
                        // question can keep `select` waiting, and a
                        // tapped reminder closes the sheet meanwhile
                        // (`closeRootPopups`). Then nothing is left to
                        // pop, and a pop would take the page under it
                        // (D05-5; D44: check after every wait).
                        final navigator = Navigator.of(context);
                        final sheet = ModalRoute.of(context);
                        await selectCurrentProperty(ref, property.id);
                        if (sheet == null || !sheet.isCurrent) return;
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
