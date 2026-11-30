import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/providers.dart';
import '../data/write/stamp.dart';
import '../domain/plan_rules.dart';

/// Today's local calendar date, as a date-only UTC value, from [clock]
/// (which returns UTC).
DateTime localToday(Clock clock) => dateOnly(clock().toLocal());

/// How long from [clock]'s time until the next local midnight. Built from
/// the local date, so a day of 23 or 25 hours (DST) ends at its midnight.
Duration untilLocalMidnight(Clock clock) {
  final now = clock().toLocal();
  return DateTime(now.year, now.month, now.day + 1).difference(now);
}

/// "Today": the phone's local calendar date, as a date-only UTC value
/// (D2, S03-24 AC2). Every screen and provider that needs today's date
/// reads it here, so they all move on together: [TodayUpdater] refreshes
/// it at local midnight and when the app resumes.
class Today extends Notifier<DateTime> {
  @override
  DateTime build() => localToday(ref.watch(clockProvider));

  /// Reads the clock again. Listeners hear of it only when the date has
  /// changed.
  void refresh() {
    final today = localToday(ref.read(clockProvider));
    if (today != state) state = today;
  }
}

final todayProvider = NotifierProvider<Today, DateTime>(Today.new);

/// Keeps [todayProvider] current while the app runs: refreshes it at each
/// local midnight and whenever the app comes back to the foreground (a
/// timer may not run while the phone sleeps).
class TodayUpdater extends ConsumerStatefulWidget {
  const TodayUpdater({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TodayUpdater> createState() => _TodayUpdaterState();
}

class _TodayUpdaterState extends ConsumerState<TodayUpdater> {
  Timer? _midnight;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _schedule();
  }

  void _schedule() {
    _midnight?.cancel();
    _midnight = Timer(untilLocalMidnight(ref.read(clockProvider)), _refresh);
  }

  void _refresh() {
    if (!mounted) return;
    ref.read(todayProvider.notifier).refresh();
    _schedule();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
