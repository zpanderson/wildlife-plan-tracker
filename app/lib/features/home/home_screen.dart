import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/data/database.dart';
import '../properties/add_property_prompt.dart';
import '../properties/current_property.dart';
import '../properties/property_switcher_sheet.dart';
import 'plan_status_card.dart';

/// Home tab: the current property and its plan (S01-7, S01-8). The
/// active-plan dashboard comes with S01-10.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentPropertyProvider);
    if (current.hasValue) {
      final property = current.value;
      if (property != null) return _PropertyHome(property: property);
      return Scaffold(
        appBar: AppBar(title: const Text('Home')),
        body: const AddPropertyPrompt(message: 'Add a property to get started'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Center(
        child: current.hasError
            ? const Text("Your properties couldn't be loaded.")
            : const CircularProgressIndicator(),
      ),
    );
  }
}

enum _HomeMenu { editProperty }

class _PropertyHome extends StatelessWidget {
  const _PropertyHome({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _PropertyTitle(name: property.name),
        actions: [
          PopupMenuButton<_HomeMenu>(
            onSelected: (item) => switch (item) {
              _HomeMenu.editProperty => context.push(
                AppRoutes.editProperty(property.id),
              ),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _HomeMenu.editProperty,
                child: Text('Edit property'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [PlanStatusCard(propertyId: property.id)],
      ),
    );
  }
}

/// The property's name with a dropdown arrow; tapping it opens "Switch
/// property" (S01-7 AC8).
class _PropertyTitle extends StatelessWidget {
  const _PropertyTitle({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      onTapHint: 'Switch property',
      child: InkWell(
        onTap: () => showPropertySwitcher(context),
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
