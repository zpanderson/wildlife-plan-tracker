import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/plan_input.dart';
import '../../core/domain/plan_reading/plan_form.dart' show PlanField;
import '../../core/domain/plan_reading/plan_reading_texts.dart';
import '../../core/domain/plan_reading/plan_says.dart';
import '../../core/widgets/coverage_banner.dart';
import 'wizard_layout.dart';
import '../../core/widgets/destructive.dart';

/// Step 3: tick the plan's activities, with the coverage warning updating
/// as boxes are ticked (S01-8 AC17–AC20). Unticking an activity that has
/// practices asks first and removes them (S01-9 AC12).
class ActivitiesStep extends ConsumerStatefulWidget {
  const ActivitiesStep({
    super.key,
    required this.draft,
    this.says = const PlanSays([]),
    required this.onBack,
    required this.onNext,
  });

  final PlanVersion draft;

  /// What the attached plan says (S14-4).
  final PlanSays says;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  ConsumerState<ActivitiesStep> createState() => _ActivitiesStepState();
}

class _ActivitiesStepState extends ConsumerState<ActivitiesStep> {
  late final Set<Activity> _ticked = widget.draft.activities.toSet();
  var _saving = false;

  Future<void> _toggle(Activity activity, bool tick) async {
    if (tick) {
      setState(() => _ticked.add(activity));
      return;
    }
    final practices =
        ref.read(practicesProvider(widget.draft.id)).value ?? const [];
    final count = practices.where((p) => p.activity == activity).length;
    if (count == 0) {
      setState(() => _ticked.remove(activity));
      return;
    }
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(removePracticesQuestion(activity, count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove != true || !mounted) return;
    await ref
        .read(planImportServiceProvider)
        .removeActivity(widget.draft.id, activity);
    if (mounted) setState(() => _ticked.remove(activity));
  }

  /// Saves the ticks and opens step 4, even with none ticked: the
  /// error-level coverage banner advises instead (S02-19 AC10, NFR-15).
  Future<void> _next() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(planImportServiceProvider)
          .saveActivitiesStep(widget.draft.id, _ticked);
      widget.onNext();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the practices loaded so unticking can count them at once.
    ref.watch(practicesProvider(widget.draft.id));
    return WizardStepBody(
      content: [
        const Text('Tick each activity your plan includes.'),
        const SizedBox(height: 16),
        CoverageBanner(activities: _ticked),
        const SizedBox(height: 8),
        for (final activity in Activity.values)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(activity.label),
            subtitle:
                _ticked.contains(activity) &&
                    widget.says.value(PlanField.planActivities, activity.name)
                ? const Text(fromYourPlanLabel)
                : null,
            value: _ticked.contains(activity),
            onChanged: (tick) => _toggle(activity, tick ?? false),
          ),
      ],
      actions: stepActions(
        onBack: widget.onBack,
        primary: 'Next',
        onPrimary: _saving ? null : _next,
      ),
    );
  }
}
