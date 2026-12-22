import 'package:material_ui/material_ui.dart';

import '../domain/formatting.dart';

/// A row for a time of day (S03-4 AC3, AC7): its [title] and the time, e.g.
/// "6:30 PM". Tapping it opens the time picker; the picked time comes back
/// through [onChanged] in minutes after midnight (D2). At least 48 dp tall.
class TimeOfDayTile extends StatelessWidget {
  const TimeOfDayTile({
    super.key,
    required this.title,
    required this.minutes,
    required this.onChanged,
    this.enabled = true,
    this.contentPadding,
  });

  final String title;

  /// Minutes after midnight, 0 to 1439.
  final int minutes;
  final ValueChanged<int> onChanged;
  final bool enabled;
  final EdgeInsetsGeometry? contentPadding;

  Future<void> _pick(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      helpText: title,
    );
    if (picked == null) return;
    final value = picked.hour * 60 + picked.minute;
    if (value != minutes) onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: enabled,
      contentPadding: contentPadding,
      title: Text(title),
      subtitle: Text(formatTimeOfDay(minutes)),
      // It can be tapped (S09-9, P4), as the count form's time fields show.
      trailing: const Icon(Icons.schedule),
      onTap: () => _pick(context),
    );
  }
}
