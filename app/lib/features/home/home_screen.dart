import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/data/database.dart';
import '../../core/domain/plan_labels.dart';
import '../log/log_work_fab.dart';
import '../plan/year_button.dart';
import '../plan/year_providers.dart';
import '../properties/add_property_prompt.dart';
import '../properties/current_property.dart';
import '../properties/property_switcher_sheet.dart';
import 'home_notice.dart';
import 'plan_dashboard.dart';
import 'plan_status_card.dart';

/// Home tab: the current property and its plan (S01-7, S01-8), and the
/// year's dashboard once a plan is saved (S01-10).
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

enum _HomeMenu { viewPlan, editProperty }

/// Home for [property]: the dashboard once it has a saved plan (S01-10),
/// else the plan card (S01-8). With a plan, the AppBar has the year button
/// and the "Log work" button shows (S01-11 AC1).
class _PropertyHome extends ConsumerStatefulWidget {
  const _PropertyHome({required this.property});

  final Property property;

  @override
  ConsumerState<_PropertyHome> createState() => _PropertyHomeState();
}

class _PropertyHomeState extends ConsumerState<_PropertyHome> {
  // Its own messenger, so "Entry saved" and Home's notices ("Plan saved as
  // version 1") show in this Scaffold, above the "Log work" button (D01-5).
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    // Fires at once too, for a notice posted before this Home was built
    // (the wizard opened by a link, with no Home underneath).
    ref.listenManual<String?>(homeNoticeProvider, (_, message) {
      if (message != null) _showNoticeAfterFrame();
    }, fireImmediately: true);
  }

  /// Shows the waiting notice once this frame is built: the listener can
  /// fire during a build, where neither the notice nor the messenger may
  /// change.
  void _showNoticeAfterFrame() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        final messenger = _messenger.currentState;
        if (!mounted || messenger == null) return;
        final message = ref.read(homeNoticeProvider.notifier).take();
        if (message == null) return;
        messenger.showSnackBar(SnackBar(content: Text(message)));
      })
      ..ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.property;
    final hasPlan = ref.watch(hasActivePlanProvider(property.id));
    return ScaffoldMessenger(
      key: _messenger,
      child: Scaffold(
        appBar: AppBar(
          title: _PropertyTitle(name: property.name),
          actions: [
            if (hasPlan) const YearButton(),
            PopupMenuButton<_HomeMenu>(
              onSelected: (item) => switch (item) {
                _HomeMenu.viewPlan => context.push(AppRoutes.plan(property.id)),
                _HomeMenu.editProperty => context.push(
                  AppRoutes.editProperty(property.id),
                ),
              },
              itemBuilder: (_) => [
                // The saved plan as the app holds it (S02-13 AC1).
                if (hasPlan)
                  const PopupMenuItem(
                    value: _HomeMenu.viewPlan,
                    child: Text(viewPlanLabel),
                  ),
                const PopupMenuItem(
                  value: _HomeMenu.editProperty,
                  child: Text('Edit property'),
                ),
              ],
            ),
          ],
        ),
        floatingActionButton: hasPlan ? const LogWorkFab() : null,
        body: hasPlan
            ? PlanDashboard(propertyId: property.id)
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [PlanStatusCard(propertyId: property.id)],
              ),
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
