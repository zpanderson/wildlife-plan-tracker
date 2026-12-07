import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/current_property.dart';
import '../../core/app/property_route.dart' show leaveDroppedRoute;
import '../../core/app/today.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/agenda.dart';
import '../../core/domain/schedule.dart';
import '../../core/widgets/schedule_widgets.dart';
import '../../core/widgets/system_bar.dart';
import 'schedule_providers.dart';

/// The Agenda (S02-18, SCH-3): what is in season in [month] and the month
/// after, for [propertyId], with what is overdue first when [month] is the
/// current month.
///
/// [propertyId] (from the monthly notification's route, AC6) becomes the
/// current property; an unknown or deleted one opens Home. Without it, the
/// Agenda is the current property's. [month] defaults to the current month.
class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key, this.propertyId, this.month});

  final String? propertyId;
  final CalendarMonth? month;

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  var _leaving = false;
  var _madeCurrent = false;

  @override
  void initState() {
    super.initState();
    final id = widget.propertyId;
    if (id == null) return;
    ref.listenManual<AsyncValue<Object?>>(propertyProvider(id), (_, next) {
      if (!next.hasValue) return;
      if (next.value == null) {
        _goHome();
      } else if (!_madeCurrent) {
        _madeCurrent = true;
        unawaited(_select(id));
      }
    }, fireImmediately: true);
  }

  /// Makes property [id] current. A map tool's "Keep editing" keeps the
  /// property that was current, and the route is dropped (D43, S05-20
  /// AC2): the Agenda closes. A tapped reminder asks before it opens the
  /// route, so this is for the routes opened another way.
  Future<void> _select(String id) async {
    if (await selectCurrentProperty(ref, id) || !mounted) return;
    leaveDroppedRoute(context);
  }

  /// Leaves for Home once this frame is built: a listener or a build may
  /// not change the route.
  void _goHome() {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) context.go(AppRoutes.home);
      })
      ..ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(agendaTitle)),
      body: _body(),
    );
  }

  Widget _body() {
    const loading = Center(child: CircularProgressIndicator());
    final String propertyId;
    if (widget.propertyId case final id?) {
      final property = ref.watch(propertyProvider(id));
      if (property.hasError) return const _Message(agendaLoadErrorMessage);
      if (!property.hasValue || property.value == null) return loading;
      propertyId = id;
    } else {
      final current = ref.watch(currentPropertyProvider);
      if (current.hasError) return const _Message(agendaLoadErrorMessage);
      if (!current.hasValue) return loading;
      final property = current.value;
      if (property == null) {
        _goHome();
        return loading;
      }
      propertyId = property.id;
    }
    if (_leaving) return loading;

    final today = ref.watch(todayProvider);
    final thisMonth = monthOf(today);
    final first = widget.month ?? thisMonth;
    final second = monthAfter(first);
    final firstIsCurrent = first == thisMonth;
    final months = [
      for (final month in [first, second])
        ref.watch(
          agendaMonthProvider((
            propertyId: propertyId,
            year: month.year,
            month: month.month,
          )),
        ),
    ];
    final overdue = firstIsCurrent
        ? ref.watch(overduePracticesProvider(propertyId))
        : const AsyncData(<OverduePractice>[]);
    final all = [...months, overdue];
    if (all.any((value) => value.hasError)) {
      return const _Message(agendaLoadErrorMessage);
    }
    if (all.any((value) => !value.hasValue)) return loading;

    void log(String practiceKey) => logPracticeToday(context, practiceKey);
    final overdueList = overdue.requireValue;
    return ListView(
      padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
      children: [
        if (overdueList.isNotEmpty)
          _Section(
            key: const ValueKey('agenda-overdue'),
            title: overdueSectionTitle,
            child: ScheduleCard(
              children: [
                for (final item in overdueList)
                  OverdueRow(
                    key: ValueKey('overdue-${item.practice.practiceKey}'),
                    overdue: item,
                    onTap: () => log(item.practice.practiceKey),
                  ),
              ],
            ),
          ),
        for (final (index, month) in months.indexed)
          _MonthSection(
            key: ValueKey('agenda-month-$index'),
            month: month.requireValue,
            // Only the current month's rows open the log form (AC3).
            onTap: index == 0 && firstIsCurrent ? log : null,
          ),
      ],
    );
  }
}

/// A month's heading and its rows, or its empty message (AC5).
class _MonthSection extends StatelessWidget {
  const _MonthSection({super.key, required this.month, this.onTap});

  final AgendaMonth month;
  final void Function(String practiceKey)? onTap;

  @override
  Widget build(BuildContext context) {
    final empty = month.emptyMessage;
    final tap = onTap;
    return _Section(
      title: month.title,
      child: empty != null
          ? Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(empty),
            )
          : ScheduleCard(
              children: [
                for (final item in month.items)
                  AgendaRow(
                    key: ValueKey(
                      'agenda-${month.year}-${month.month}-'
                      '${item.practice.practiceKey}',
                    ),
                    item: item,
                    onTap: tap == null
                        ? null
                        : () => tap(item.practice.practiceKey),
                  ),
              ],
            ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [ScheduleSectionTitle(title), child],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}
