import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/backup.dart' show backupAndRestoreLabel;
import '../../core/app/current_property.dart';
import '../../core/app/notifications.dart';
import '../../core/app/property_labels.dart';
import '../../core/app/reminder_settings.dart' show remindersLabel;
import '../../core/app/screen_notice.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/database.dart';
import '../../core/domain/about_texts.dart' show aboutLabel;
import '../../core/domain/plan_labels.dart';
import '../../core/widgets/add_property_prompt.dart';
import '../../core/widgets/log_work_fab.dart';
import '../../core/widgets/property_switcher_sheet.dart';
import '../../core/widgets/year_button.dart';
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
        appBar: AppBar(
          title: const Text('Home'),
          // A new phone starts here: a restore needs no property (S03-26).
          actions: [
            PopupMenuButton<_HomeMenu>(
              onSelected: (item) => context.push(switch (item) {
                _HomeMenu.reminders => AppRoutes.reminders,
                _HomeMenu.about => AppRoutes.about,
                _ => AppRoutes.backup,
              }),
              itemBuilder: (_) => const [
                // The settings are the phone's, for every property (S03-4).
                PopupMenuItem(
                  value: _HomeMenu.reminders,
                  child: Text(remindersLabel),
                ),
                PopupMenuItem(
                  value: _HomeMenu.backup,
                  child: Text(backupAndRestoreLabel),
                ),
                // S03-20 AC1: it needs no property.
                PopupMenuItem(value: _HomeMenu.about, child: Text(aboutLabel)),
              ],
            ),
          ],
        ),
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

enum _HomeMenu {
  viewPlan,
  propertyDetails,
  editProperty,
  reminders,
  backup,
  about,
}

/// Home for [property]: the dashboard once it has a saved plan (S01-10),
/// else the plan card (S01-8). With a plan, the AppBar has the year button
/// and the "Log work" button shows (S01-11 AC1).
class _PropertyHome extends ConsumerStatefulWidget {
  const _PropertyHome({required this.property});

  final Property property;

  @override
  ConsumerState<_PropertyHome> createState() => _PropertyHomeState();
}

class _PropertyHomeState extends ConsumerState<_PropertyHome>
    with ScreenNoticeHost {
  // Its own messenger, so "Entry saved" and Home's notices ("Plan saved as
  // version 1") show in this Scaffold, above the "Log work" button (D01-5).
  @override
  NotifierProvider<ScreenNotice, String?> get noticeProvider =>
      homeNoticeProvider;

  /// Whether this Home asked for the notification permission (S03-5 AC9).
  var _permissionAsked = false;

  /// The first time Home shows an active plan, asks for the permission to
  /// show notifications, once per phone (S03-5 AC9).
  void _askNotificationPermission() {
    if (_permissionAsked) return;
    _permissionAsked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(notificationPermissionProvider).askOnce());
    });
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.property;
    final hasPlan = ref.watch(hasActivePlanProvider(property.id));
    if (hasPlan) _askNotificationPermission();
    return ScaffoldMessenger(
      key: messengerKey,
      child: Scaffold(
        appBar: AppBar(
          title: _PropertyTitle(name: property.name),
          actions: [
            if (hasPlan) const YearButton(),
            PopupMenuButton<_HomeMenu>(
              onSelected: (item) => switch (item) {
                _HomeMenu.viewPlan => context.push(AppRoutes.plan(property.id)),
                _HomeMenu.propertyDetails => context.push(
                  AppRoutes.propertyDetails(property.id),
                ),
                _HomeMenu.editProperty => context.push(
                  AppRoutes.editProperty(property.id),
                ),
                _HomeMenu.reminders => context.push(AppRoutes.reminders),
                _HomeMenu.backup => context.push(AppRoutes.backup),
                _HomeMenu.about => context.push(AppRoutes.about),
              },
              itemBuilder: (_) => [
                // The saved plan as the app holds it (S02-13 AC1).
                if (hasPlan)
                  const PopupMenuItem(
                    value: _HomeMenu.viewPlan,
                    child: Text(viewPlanLabel),
                  ),
                // S03-1 AC4.
                const PopupMenuItem(
                  value: _HomeMenu.propertyDetails,
                  child: Text(propertyDetailsLabel),
                ),
                const PopupMenuItem(
                  value: _HomeMenu.editProperty,
                  child: Text(editPropertyLabel),
                ),
                // S03-4 AC1.
                const PopupMenuItem(
                  value: _HomeMenu.reminders,
                  child: Text(remindersLabel),
                ),
                // S03-26 AC2.
                const PopupMenuItem(
                  value: _HomeMenu.backup,
                  child: Text(backupAndRestoreLabel),
                ),
                // S03-20 AC1.
                const PopupMenuItem(
                  value: _HomeMenu.about,
                  child: Text(aboutLabel),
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
