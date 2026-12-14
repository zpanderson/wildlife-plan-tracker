import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/route_visibility.dart';
import '../../core/app/today.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/census/census_advice.dart';
import '../../core/domain/census/route_rules.dart';
import '../../core/domain/census/visible_acres.dart';
import '../../core/domain/map/geometry.dart' show lengthMeters;
import '../../core/domain/map/map_views.dart' show featureHistory;
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/system_bar.dart';

/// "Visible acres" (S07-6 AC2, AC6, AC7; design 6.1, 6.5): route
/// [featureId]'s name, the length of its line on today's map, and its live
/// measurements newest first, the one in effect today chipped "In effect
/// now", with "Add a measurement". A row opens "Edit measurement". The
/// screen follows the route: once it is deleted, it says so.
///
/// Opened from the route's sheet on the Map tab and, later, from the
/// count's form (S07-8), through `AppRoutes.routeVisibility` (D10).
class VisibleAcresScreen extends ConsumerWidget {
  const VisibleAcresScreen({super.key, required this.featureId});

  final String featureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feature = ref.watch(routeFeatureProvider(featureId));
    final rows = ref.watch(routeMeasurementsProvider(featureId));
    final today = ref.watch(todayProvider);
    if (feature.hasError || rows.hasError) {
      return const _Message(VisibleAcresTexts.loadFailed);
    }
    if (!feature.hasValue || !rows.hasValue) return const _Message(null);
    final stored = feature.requireValue;
    if (stored == null || stored.deletedAt != null) {
      return const _Message(VisibleAcresTexts.featureDeleted);
    }
    final info = stored.info;
    final history = featureHistory(info);
    final line = routeLineToday(history);
    final mappedMeters = line == null ? null : lengthMeters(line);
    final infos = rows.requireValue;
    final measurements = routeRuleMeasurements(infos);
    final inEffect = measurementInEffect(measurements, today);
    final notes = {for (final row in infos) row.id: row.notes};
    final changed = routeChangedAdvice(
      shapeChangedOn: routeShapeChangedOn(history),
      measurements: measurements,
    );
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(VisibleAcresTexts.title)),
      body: ListView(
        key: const ValueKey('visible-acres-list'),
        padding: padAboveSystemBar(
          context,
          const EdgeInsets.symmetric(vertical: 16),
        ),
        children: [
          _Padded(
            Text(
              info.name,
              key: const ValueKey('visible-acres-name'),
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (mappedMeters != null)
            _Padded(
              Text(
                mappedLineText(mappedMeters),
                key: const ValueKey('visible-acres-mapped'),
                style: theme.textTheme.bodyLarge,
              ),
            ),
          if (changed != null)
            _Padded(
              AdviceView(
                changed,
                key: const ValueKey('visible-acres-route-changed'),
              ),
            ),
          const SizedBox(height: 8),
          if (measurements.isEmpty)
            const _Padded(
              Text(
                VisibleAcresTexts.noneYet,
                key: ValueKey('visible-acres-none'),
              ),
            )
          else
            for (final (i, measurement) in newestFirst(
              measurements,
            ).indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
              _MeasurementRow(
                measurement: measurement,
                acres: runAcres(
                  measurement,
                  mappedLengthMeters: mappedMeters,
                ).visibleAcres,
                notes: notes[measurement.id],
                inEffectNow: measurement.id == inEffect?.id,
                milesAdvice:
                    measurement.id == inEffect?.id && mappedMeters != null
                    ? routeMilesAdvice(
                        mappedMeters: mappedMeters,
                        measuredMiles: measurement.routeMiles,
                      )
                    : null,
                onTap: () => unawaited(
                  context.push<void>(
                    AppRoutes.editRouteMeasurement(featureId, measurement.id),
                  ),
                ),
              ),
            ],
          const SizedBox(height: 16),
          _Padded(
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const ValueKey('visible-acres-add'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => unawaited(
                    context.push<void>(
                      AppRoutes.newRouteMeasurement(featureId),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text(VisibleAcresTexts.add),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [child] with the screen's side padding.
class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: child,
  );
}

/// The screen with [text] in place of its list ("This feature was
/// deleted."), or loading with none.
class _Message extends StatelessWidget {
  const _Message(this.text);

  final String? text;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    return Scaffold(
      appBar: AppBar(title: const Text(VisibleAcresTexts.title)),
      body: Center(
        child: text == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  text,
                  key: const ValueKey('visible-acres-message'),
                  textAlign: TextAlign.center,
                ),
              ),
      ),
    );
  }
}

/// One measurement (S07-6 AC2): "From Sep 1, 2026 · 380.00 visible acres",
/// the "In effect now" chip, "8.40 miles driven", "From 78 visibility
/// readings" and its notes, and under the one in effect now the advice
/// when its miles and the map's line differ (AC6). Tapping it opens "Edit
/// measurement" (AC4).
class _MeasurementRow extends StatelessWidget {
  const _MeasurementRow({
    required this.measurement,
    required this.acres,
    required this.notes,
    required this.inEffectNow,
    required this.milesAdvice,
    required this.onTap,
  });

  final VisibilityMeasurement measurement;
  final double? acres;
  final String? notes;
  final bool inEffectNow;
  final Advice? milesAdvice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final miles = measurement.routeMiles;
    final readings = measurement.readings;
    final notes = this.notes;
    final advice = milesAdvice;
    return InkWell(
      key: ValueKey('measurement-${measurement.id}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                measurementRowTitle(measurement, acres),
                style: theme.textTheme.bodyLarge,
              ),
              if (inEffectNow)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Chip(
                      key: const ValueKey('measurement-in-effect-now'),
                      avatar: const Icon(Icons.check_circle_outline),
                      label: const Text(VisibleAcresTexts.inEffectNow),
                    ),
                  ),
                ),
              if (readings != null)
                Text(fromReadingsText(readings.length), style: secondary),
              if (miles != null) Text(milesDrivenText(miles), style: secondary),
              if (notes != null && notes.isNotEmpty)
                Text(notes, style: secondary),
              if (advice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: AdviceView(
                    advice,
                    key: const ValueKey('measurement-miles-advice'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
