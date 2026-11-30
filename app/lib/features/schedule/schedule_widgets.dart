import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/domain/agenda.dart';
import '../../core/domain/schedule.dart';
import '../plan/status_pill.dart';

/// The Agenda screen's title (S02-18 AC1).
const agendaTitle = 'Agenda';

/// The Agenda's first section, when the first month is the current one
/// (S02-18 AC4).
const overdueSectionTitle = 'Overdue';

/// Home's overdue section (S02-18 AC9).
const overduePracticesTitle = 'Overdue practices';

/// The chip of an overdue practice (the shared labels' chips).
const overdueLabel = 'Overdue';

/// Home's button under "Scheduled in `<Month>`" (S02-18 AC8).
const seeAllInAgendaLabel = 'See all in agenda';

/// Home's "Scheduled in `<Month>`" with nothing left to do (S02-18 AC8).
const nothingLeftThisMonthMessage = 'Nothing left to do this month.';

/// The Agenda when its data can't be read.
const agendaLoadErrorMessage = "Your agenda couldn't be loaded.";

/// The snackbar after an entry is saved from the Agenda or Home's schedule
/// sections, as after "Log work" (S01-11).
const entrySavedMessage = 'Entry saved';

/// Opens the "Log work" form for [practiceKey] with the date set to today,
/// whatever year Home shows (S02-18 AC3), and shows "Entry saved" when an
/// entry was saved.
Future<void> logPracticeToday(BuildContext context, String practiceKey) async {
  final saved = await context.push<bool>(
    AppRoutes.logPractice(practiceKey, dateToday: true),
  );
  if (saved != true || !context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text(entrySavedMessage)));
}

/// An agenda item (S02-18 AC2): the description, "`<activity>` · `<window>`"
/// with the tag when there is one, the status chip, and the progress text
/// when the practice has a target. Tappable only when [onTap] is set (rows
/// of the current month, AC3).
class AgendaRow extends StatelessWidget {
  const AgendaRow({super.key, required this.item, this.onTap});

  final AgendaItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = item.progressLabel;
    return _Tappable(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.practice.description,
                      style: theme.textTheme.bodyLarge,
                    ),
                    Text(
                      agendaSubtitle(item),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill.status(item.status),
            ],
          ),
          if (progress != null) ...[const SizedBox(height: 6), Text(progress)],
        ],
      ),
    );
  }
}

/// An overdue practice (S02-18 AC4, AC9): the description, "Window ended
/// Sep 30" and the chip "Overdue". Tapping it opens the log form.
class OverdueRow extends StatelessWidget {
  const OverdueRow({super.key, required this.overdue, required this.onTap});

  final OverduePractice overdue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Tappable(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  overdue.practice.description,
                  style: theme.textTheme.bodyLarge,
                ),
                Text(
                  windowEndedLabel(overdue),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const StatusPill(label: overdueLabel, tone: PillTone.caution),
        ],
      ),
    );
  }
}

/// A row's padding, and an ink response at least 48 dp tall when [onTap]
/// is set (NFR-5).
class _Tappable extends StatelessWidget {
  const _Tappable({required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final padded = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: child,
      ),
    );
    final tap = onTap;
    return tap == null ? padded : InkWell(onTap: tap, child: padded);
  }
}

/// A section heading on the Agenda and Home.
class ScheduleSectionTitle extends StatelessWidget {
  const ScheduleSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

/// A card of rows separated by dividers.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      // Ink responses stay inside the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            child,
          ],
        ],
      ),
    );
  }
}
